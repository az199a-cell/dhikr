import Foundation

/// A rest period inside the day: no reminders between `start` and `end` (minutes from midnight).
struct RestPeriod: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var start: Int
    var end: Int
}

enum Destination: String, Codable, CaseIterable {
    case phone, band, both
}

enum AppLanguage: String, Codable {
    case ar, en
}

/// Everything the user sets. Saved as JSON in UserDefaults on every change.
struct Settings: Codable, Equatable {
    var interval: Int = 15                 // minutes, 1...180
    var windowStart: Int = 7 * 60          // minutes from midnight
    var windowEnd: Int = 2 * 60
    var windowSet: Bool = false            // the user must choose the window once
    var rests: [RestPeriod] = [RestPeriod(name: "القيلولة", start: 15 * 60, end: 16 * 60)]
    var destination: Destination = .both
    var varyVibration: Bool = true
    var language: AppLanguage = Locale.preferredLanguages.first?.hasPrefix("ar") == false ? .en : .ar
    var running: Bool = false

    // Adhkar screen
    var adhkarAuto: Bool = true            // auto-advance once-said adhkar
    var readSpeed: Int = 1                 // 0 calm, 1 medium, 2 fast
    var advanceSpeed: Int = 1              // pause after completing a dhikr: 0 fast, 1 balanced, 2 calm
    var adhkarGuideSeen: Bool = false

    static let key = "dhikr.settings.v1"

    static func load() -> Settings {
        guard let data = UserDefaults.standard.data(forKey: key),
              let s = try? JSONDecoder().decode(Settings.self, from: data) else { return Settings() }
        return s
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: Settings.key)
        }
    }
}

/// Pure schedule rules (window across midnight, rests, next reminder).
enum Schedule {
    static func minuteOfDay(_ date: Date, calendar: Calendar = .current) -> Int {
        let c = calendar.dateComponents([.hour, .minute], from: date)
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }

    /// Length of the daily window in minutes (equal start and end = all day).
    static func windowLength(_ s: Settings) -> Int {
        let l = (s.windowEnd - s.windowStart + 1440) % 1440
        return l == 0 ? 1440 : l
    }

    /// Minutes passed since the window started (0..<1440).
    static func passed(_ minute: Int, _ s: Settings) -> Int {
        (minute - s.windowStart + 1440) % 1440
    }

    static func inWindow(_ minute: Int, _ s: Settings) -> Bool {
        passed(minute, s) < windowLength(s)
    }

    static func rest(at minute: Int, _ s: Settings) -> RestPeriod? {
        s.rests.first { r in
            let len = (r.end - r.start + 1440) % 1440
            return len > 0 && (minute - r.start + 1440) % 1440 < len
        }
    }

    static func isActive(_ date: Date, _ s: Settings) -> Bool {
        let m = minuteOfDay(date)
        return inWindow(m, s) && rest(at: m, s) == nil
    }

    /// The first active moment at or after `date`, scanning minute by minute (at most two days).
    static func firstActive(onOrAfter date: Date, _ s: Settings) -> Date? {
        var d = date
        for _ in 0..<(2 * 1440) {
            if isActive(d, s) { return d }
            let next = Calendar.current.date(byAdding: .minute, value: 1, to: d) ?? d.addingTimeInterval(60)
            // snap to the start of the next minute
            let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: next)
            d = Calendar.current.date(from: comps) ?? next
        }
        return nil
    }

    /// Next reminder after `last`. A reminder that falls outside the window or inside a rest
    /// moves to the first active minute. If the app was suspended and the time already passed,
    /// remind once now, never a burst.
    static func next(after last: Date, now: Date, _ s: Settings) -> Date? {
        let candidate = last.addingTimeInterval(TimeInterval(s.interval * 60))
        if candidate <= now {
            return firstActive(onOrAfter: now, s)
        }
        if isActive(candidate, s) { return candidate }
        return firstActive(onOrAfter: candidate, s)
    }
}

/// Formatting with Western digits in both languages, as the user asked.
enum Fmt {
    static func time(_ minute: Int, ar: Bool, suffix: Bool = true) -> String {
        let h = (minute / 60) % 24, m = minute % 60
        let h12 = (h + 11) % 12 + 1
        let base = m == 0 && !suffix ? "\(h12)" : String(format: "%d:%02d", h12, m)
        guard suffix else { return String(format: "%d:%02d", h12, m) }
        let am = h < 12
        return ar ? "\u{200E}\(base) \(am ? "ص" : "م")" : "\(base) \(am ? "AM" : "PM")"
    }

    static func short(_ minute: Int, ar: Bool) -> String {
        let h = (minute / 60) % 24, m = minute % 60
        let h12 = (h + 11) % 12 + 1
        let base = m == 0 ? "\(h12)" : String(format: "%d:%02d", h12, m)
        let am = h < 12
        return ar ? "\u{200E}\(base) \(am ? "ص" : "م")" : "\(base) \(am ? "AM" : "PM")"
    }

    static func hijri(_ date: Date, ar: Bool) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .islamicUmmAlQura)
        f.locale = Locale(identifier: ar ? "ar@numbers=latn" : "en_US_POSIX")
        f.dateFormat = ar ? "EEEE d MMMM y" : "EEEE, d MMMM y"
        return f.string(from: date) + (ar ? " هـ" : " AH")
    }

    static func gregorian(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "d MMM yyyy"
        return f.string(from: date)
    }

    static func duration(_ minutes: Int, ar: Bool) -> String {
        let h = minutes / 60, m = minutes % 60
        if ar {
            let hp = arabicCount(h, one: "ساعة", two: "ساعتان", few: "ساعات")
            let mp = arabicCount(m, one: "دقيقة", two: "دقيقتان", few: "دقائق")
            return [hp, mp].filter { !$0.isEmpty }.joined(separator: " و")
        }
        let hp = h == 0 ? "" : "\(h) h"
        let mp = m == 0 ? "" : "\(m) min"
        return [hp, mp].filter { !$0.isEmpty }.joined(separator: " ")
    }

    /// Arabic counted noun: 1 ساعة, 2 ساعتان, 3–10 ساعات, 11 and up ساعة (singular).
    private static func arabicCount(_ n: Int, one: String, two: String, few: String) -> String {
        switch n {
        case 0: return ""
        case 1: return one
        case 2: return two
        case 3...10: return "\(n) \(few)"
        default: return "\(n) \(one)"
        }
    }
}
