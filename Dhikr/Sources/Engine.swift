import Foundation
import AVFoundation
import AudioToolbox
import UserNotifications
import UIKit

/// Keeps the app alive in the background with a silent audio loop that mixes with other audio,
/// and fires reminders: a varied vibration on the phone and/or a silent notification for the band
/// that is removed after 8 seconds. A watchdog notification tells the user if iOS stopped the app.
final class ReminderEngine: NSObject {
    static let shared = ReminderEngine()

    var settings: Settings = Settings.load()
    var onFire: ((Date) -> Void)?

    private var player: AVAudioPlayer?
    private var timer: DispatchSourceTimer?
    private(set) var lastFire: Date = Date()
    private(set) var nextFire: Date?
    private var patternIndex = Int.random(in: 0..<ReminderEngine.patterns.count)
    private var phraseIndex = 0
    private let center = UNUserNotificationCenter.current()

    // MARK: Vibration patterns (system sound id, pause before it in seconds)
    static let vibrate: SystemSoundID = 4095   // kSystemSoundID_Vibrate
    static let peek: SystemSoundID = 1519
    static let pop: SystemSoundID = 1520
    static let nope: SystemSoundID = 1521

    static let patterns: [[(SystemSoundID, Double)]] = [
        [(vibrate, 0)],                                            // one long
        [(pop, 0), (pop, 0.18), (pop, 0.18)],                      // three taps
        [(vibrate, 0), (pop, 0.7)],                                // long then tap
        [(peek, 0), (pop, 0.25), (nope, 0.3)],                     // rising
        [(nope, 0), (nope, 0.45)],                                 // double
        [(pop, 0), (vibrate, 0.3)],                                // tap then long
        [(peek, 0), (peek, 0.15), (peek, 0.15), (pop, 0.3)],       // ripple
        [(vibrate, 0), (vibrate, 0.6)],                            // two long
    ]

    static let phrases = [
        "سبحان الله", "الحمد لله", "لا إله إلا الله", "الله أكبر",
        "أستغفر الله", "سبحان الله وبحمده", "لا حول ولا قوة إلا بالله", "اللهم صلِّ على محمد",
    ]

    private override init() {
        super.init()
        NotificationCenter.default.addObserver(self, selector: #selector(audioInterrupted(_:)),
                                               name: AVAudioSession.interruptionNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(mediaReset),
                                               name: AVAudioSession.mediaServicesWereResetNotification, object: nil)
    }

    // MARK: Lifecycle

    func apply(_ s: Settings) {
        let wasRunning = settings.running && settings.windowSet
        let changedTiming = s.interval != settings.interval || s.windowStart != settings.windowStart
            || s.windowEnd != settings.windowEnd || s.rests != settings.rests
        settings = s
        let shouldRun = s.running && s.windowSet
        if shouldRun && !wasRunning {
            start()
        } else if !shouldRun && wasRunning {
            stop()
        } else if shouldRun && changedTiming {
            lastFire = Date()
            plan()
        }
    }

    func start() {
        lastFire = Date()
        startAudio()
        startTimer()
        plan()
    }

    func stop() {
        timer?.cancel()
        timer = nil
        player?.stop()
        player = nil
        nextFire = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        center.removePendingNotificationRequests(withIdentifiers: ["watchdog"])
    }

    /// Called when the app returns to the foreground: make sure everything still runs.
    func resume() {
        guard settings.running && settings.windowSet else { return }
        if player?.isPlaying != true { startAudio() }
        if timer == nil { startTimer() }
        tick()
    }

    private func plan() {
        nextFire = Schedule.next(after: lastFire, now: Date(), settings)
        scheduleWatchdog()
    }

    // MARK: Audio keep-alive

    private func startAudio() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
        } catch {
            print("audio session error: \(error)")
        }
        guard let url = Bundle.main.url(forResource: "silence", withExtension: "wav") else { return }
        do {
            let p = try AVAudioPlayer(contentsOf: url)
            p.numberOfLoops = -1
            p.volume = 0.01
            p.prepareToPlay()
            p.play()
            player = p
        } catch {
            print("audio player error: \(error)")
        }
    }

    @objc private func audioInterrupted(_ note: Notification) {
        guard let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }
        if type == .ended, settings.running, settings.windowSet {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                try? AVAudioSession.sharedInstance().setActive(true)
                self?.player?.play()
                if self?.player?.isPlaying != true { self?.startAudio() }
            }
        }
    }

    @objc private func mediaReset() {
        guard settings.running, settings.windowSet else { return }
        player = nil
        startAudio()
    }

    // MARK: Timer

    private func startTimer() {
        timer?.cancel()
        let t = DispatchSource.makeTimerSource(queue: .main)
        t.schedule(deadline: .now() + 1, repeating: 5, leeway: .seconds(1))
        t.setEventHandler { [weak self] in self?.tick() }
        t.resume()
        timer = t
    }

    private func tick() {
        guard settings.running, settings.windowSet else { return }
        if player?.isPlaying != true { player?.play() }
        let now = Date()
        guard let due = nextFire else { plan(); return }
        if now >= due {
            if Schedule.isActive(now, settings) { fire() }
            lastFire = now
            plan()
        }
    }

    // MARK: Firing

    func fire(test: Bool = false) {
        let dest = settings.destination
        if dest != .band || test { vibrate() }
        if dest != .phone && !test { notifyBand() }
        onFire?(Date())
    }

    func vibrate() {
        if settings.varyVibration {
            var k = Int.random(in: 0..<Self.patterns.count)
            if k == patternIndex { k = (k + 1) % Self.patterns.count }
            patternIndex = k
        } else {
            patternIndex = 0
        }
        var delay = 0.0
        for (sound, pause) in Self.patterns[patternIndex] {
            delay += pause
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                // The alert form of the vibration is the one iOS honours most reliably,
                // including when other audio is playing.
                if sound == Self.vibrate {
                    AudioServicesPlayAlertSoundWithCompletion(sound, nil)
                } else {
                    AudioServicesPlaySystemSound(sound)
                }
                // While the app is on screen, also play the Taptic Engine directly.
                if UIApplication.shared.applicationState == .active {
                    switch sound {
                    case Self.vibrate: UINotificationFeedbackGenerator().notificationOccurred(.warning)
                    case Self.nope: UINotificationFeedbackGenerator().notificationOccurred(.error)
                    case Self.pop: UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
                    default: UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    }
                }
            }
        }
    }

    private func notifyBand() {
        let content = UNMutableNotificationContent()
        // A different title every time: some bands skip the vibration for an alert that looks
        // exactly like the one before it.
        let phrase = Self.phrases[phraseIndex % Self.phrases.count]
        phraseIndex += 1
        content.title = phrase
        content.body = "منبه الذكر · " + Fmt.time(Schedule.minuteOfDay(Date()), ar: true)
        // A silent sound file, not "no sound": iOS marks soundless notifications as silent when it
        // forwards them to bands (ANCS), and Mi Band then may not vibrate for them.
        content.sound = UNNotificationSound(named: UNNotificationSoundName("silence.wav"))
        content.threadIdentifier = "dhikr"
        if #available(iOS 15.0, *) { content.interruptionLevel = .active }
        let id = "band-\(UUID().uuidString)"
        let req = UNNotificationRequest(identifier: id, content: content, trigger: nil)
        center.add(req)
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) { [weak self] in
            self?.center.removeDeliveredNotifications(withIdentifiers: [id])
        }
    }

    /// One pending notification a little after the next reminder. Each reminder pushes it later,
    /// so it only appears if iOS stopped the app.
    private func scheduleWatchdog() {
        center.removePendingNotificationRequests(withIdentifiers: ["watchdog"])
        guard settings.running, settings.windowSet, let next = nextFire else { return }
        let fireAt = next.addingTimeInterval(5 * 60)
        let secs = max(60, fireAt.timeIntervalSinceNow)
        let content = UNMutableNotificationContent()
        let l = L(ar: settings.language == .ar)
        content.title = l.stoppedTitle
        content.body = l.stoppedBody
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: secs, repeats: false)
        center.add(UNNotificationRequest(identifier: "watchdog", content: content, trigger: trigger))
    }

    // MARK: Permission

    func requestNotifications(_ done: ((Bool) -> Void)? = nil) {
        center.requestAuthorization(options: [.alert, .sound, .badge]) { ok, _ in
            DispatchQueue.main.async { done?(ok) }
        }
    }

    func notificationsAllowed(_ done: @escaping (Bool) -> Void) {
        center.getNotificationSettings { s in
            DispatchQueue.main.async {
                done(s.authorizationStatus == .authorized || s.authorizationStatus == .provisional)
            }
        }
    }
}

/// Shows band notifications while the app is open too, without sound.
final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        if notification.request.identifier == "watchdog" {
            completionHandler([])
        } else {
            completionHandler([.banner, .list, .sound])
        }
    }
}
