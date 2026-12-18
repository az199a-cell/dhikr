import SwiftUI
import UserNotifications

struct Dhikr: Identifiable {
    let id = UUID()
    let text: String
    let count: Int
    let source: String
    let quran: Bool
}

final class AppState: ObservableObject {
    @Published var settings: Settings {
        didSet {
            guard settings != oldValue else { return }
            settings.save()
            ReminderEngine.shared.apply(settings)
        }
    }
    @Published var now = Date()
    @Published var lastFire: Date?

    let location = LocationProvider()
    private var clock: Timer?

    init() {
        let s = Settings.load()
        settings = s
        ReminderEngine.shared.settings = s
        ReminderEngine.shared.onFire = { [weak self] d in self?.lastFire = d }
        if s.running && s.windowSet { ReminderEngine.shared.start() }
        clock = Timer.scheduledTimer(withTimeInterval: 20, repeats: true) { [weak self] _ in
            self?.now = Date()
        }
    }

    var ar: Bool { settings.language == .ar }
    var l: L { L(ar: ar) }

    var phase: SkyPhase { Sun.phase(at: now, lat: location.lat, lon: location.lon) }

    func foreground() {
        now = Date()
        location.request()
        ReminderEngine.shared.resume()
    }
}

@main
struct DhikrApp: App {
    @StateObject private var state = AppState()
    @Environment(\.scenePhase) private var scenePhase
    private static let notificationDelegate = NotificationDelegate()

    init() {
        UNUserNotificationCenter.current().delegate = Self.notificationDelegate
    }

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(state)
                .environment(\.layoutDirection, state.ar ? .rightToLeft : .leftToRight)
                .preferredColorScheme(.light)
                .onChange(of: scenePhase) { p in
                    if p == .active { state.foreground() }
                }
                .onAppear { state.foreground() }
        }
    }
}
