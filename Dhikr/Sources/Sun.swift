import Foundation

enum SkyPhase { case day, maghrib, night }

/// Sunrise and sunset by the NOAA algorithm, computed on the device.
enum Sun {
    /// Minutes from local midnight, or nil on polar days.
    static func times(for date: Date, lat: Double, lon: Double, tz: TimeZone = .current) -> (rise: Double, set: Double)? {
        let cal = Calendar(identifier: .gregorian)
        let doy = Double(cal.ordinality(of: .day, in: .year, for: date) ?? 1)
        let gamma = 2 * Double.pi / 365 * (doy - 1)
        let eqTime = 229.18 * (0.000075 + 0.001868 * cos(gamma) - 0.032077 * sin(gamma)
                               - 0.014615 * cos(2 * gamma) - 0.040849 * sin(2 * gamma))
        let decl = 0.006918 - 0.399912 * cos(gamma) + 0.070257 * sin(gamma) - 0.006758 * cos(2 * gamma)
            + 0.000907 * sin(2 * gamma) - 0.002697 * cos(3 * gamma) + 0.00148 * sin(3 * gamma)
        let latR = lat * .pi / 180
        let zenith = 90.833 * Double.pi / 180
        let cosHA = cos(zenith) / (cos(latR) * cos(decl)) - tan(latR) * tan(decl)
        guard cosHA >= -1, cosHA <= 1 else { return nil }
        let ha = acos(cosHA) * 180 / .pi
        let offset = Double(tz.secondsFromGMT(for: date)) / 60
        let rise = 720 - 4 * (lon + ha) - eqTime + offset
        let set = 720 - 4 * (lon - ha) - eqTime + offset
        return (rise, set)
    }

    static func phase(at date: Date, lat: Double, lon: Double) -> SkyPhase {
        let m = Double(Schedule.minuteOfDay(date))
        guard let t = times(for: date, lat: lat, lon: lon) else { return .day }
        if abs(m - t.rise) <= 40 || abs(m - t.set) <= 40 { return .maghrib }
        return (m > t.rise && m < t.set) ? .day : .night
    }

    /// Moon age in days (0 = new moon) from a known new moon, 6 Jan 2000 18:14 UTC.
    static func moonAge(_ date: Date) -> Double {
        let ref = Date(timeIntervalSince1970: 947182440)
        let synodic = 29.530588853
        let days = date.timeIntervalSince(ref) / 86400
        let a = days.truncatingRemainder(dividingBy: synodic)
        return a < 0 ? a + synodic : a
    }
}

/// Sun times are always computed for Riyadh; the app never asks for the location.
enum Riyadh {
    static let lat = 24.71
    static let lon = 46.68
}
