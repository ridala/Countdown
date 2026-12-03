import Foundation

/// A calendar-only date without time-of-day or time-zone offset.
/// Storing civil dates prevents a saved start date from shifting when the system time zone changes.
public struct CivilDate: Hashable, Comparable, Codable, Sendable, CustomStringConvertible {
    public let year: Int
    public let month: Int
    public let day: Int

    public init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    public init(date: Date, calendar: Calendar) {
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        self.year = components.year ?? 1970
        self.month = components.month ?? 1
        self.day = components.day ?? 1
    }

    public init?(isoString: String) {
        let parts = isoString.trimmingCharacters(in: .whitespacesAndNewlines).split(separator: "-")
        guard parts.count == 3,
              parts[0].count == 4,
              parts[1].count == 2,
              parts[2].count == 2,
              parts.allSatisfy({ $0.allSatisfy { $0.isASCII && $0.isWholeNumber } }),
              let year = Int(parts[0]),
              let month = Int(parts[1]),
              let day = Int(parts[2])
        else {
            return nil
        }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        let components = DateComponents(year: year, month: month, day: day, hour: 12)
        guard let date = calendar.date(from: components) else {
            return nil
        }
        let roundTrip = calendar.dateComponents([.year, .month, .day], from: date)
        guard roundTrip.year == year, roundTrip.month == month, roundTrip.day == day else {
            return nil
        }

        self.year = year
        self.month = month
        self.day = day
    }

    public var isoString: String {
        String(format: "%04d-%02d-%02d", year, month, day)
    }

    public var description: String {
        isoString
    }

    /// Resolves this civil date to the start of that local day in the given calendar.
    public func date(in calendar: Calendar) -> Date {
        let components = DateComponents(year: year, month: month, day: day)
        if let resolved = calendar.date(from: components) {
            return calendar.startOfDay(for: resolved)
        }
        return Date(timeIntervalSince1970: 0)
    }

    /// Resolves this civil date to local noon, avoiding midnight DST transitions during day stepping.
    public func noonDate(in calendar: Calendar) -> Date {
        let components = DateComponents(year: year, month: month, day: day, hour: 12, minute: 0, second: 0)
        return calendar.date(from: components) ?? date(in: calendar)
    }

    public static func localCalendar(
        timeZone: TimeZone = .current,
        locale: Locale = .current
    ) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        calendar.locale = locale
        return calendar
    }

    public static func < (lhs: CivilDate, rhs: CivilDate) -> Bool {
        if lhs.year != rhs.year { return lhs.year < rhs.year }
        if lhs.month != rhs.month { return lhs.month < rhs.month }
        return lhs.day < rhs.day
    }
}
