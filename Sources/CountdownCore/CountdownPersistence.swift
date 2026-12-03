import Foundation

public struct CountdownPersistence {
    public enum Keys {
        public static let startDate = "countdown.startDate"
        public static let totalDays = "countdown.totalDays"
        public static let excludeWeekends = "countdown.excludeWeekends"
        public static let weekendLength = "countdown.weekendLength"
    }

    private let userDefaults: UserDefaults

    public init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
    }

    public func load(defaultToday: CivilDate) -> CountdownConfiguration {
        let startDate: CivilDate
        if let rawDate = userDefaults.string(forKey: Keys.startDate),
           let parsed = CivilDate(isoString: rawDate) {
            startDate = parsed
        } else {
            startDate = defaultToday
        }

        let totalDays: Int
        if let storedTotal = userDefaults.object(forKey: Keys.totalDays) as? Int,
           CountdownConfiguration.validTotalDaysRange.contains(storedTotal) {
            totalDays = storedTotal
        } else {
            totalDays = CountdownConfiguration.defaultTotalDays
        }

        let excludeWeekends: Bool
        if let storedExclude = userDefaults.object(forKey: Keys.excludeWeekends) as? Bool {
            excludeWeekends = storedExclude
        } else {
            excludeWeekends = CountdownConfiguration.defaultExcludeWeekends
        }

        let weekendLength: Int
        if let storedWeekend = userDefaults.object(forKey: Keys.weekendLength) as? Int,
           CountdownConfiguration.validWeekendLengthRange.contains(storedWeekend) {
            weekendLength = storedWeekend
        } else {
            weekendLength = CountdownConfiguration.defaultWeekendLength
        }

        return CountdownConfiguration(
            startDate: startDate,
            totalDays: totalDays,
            excludeWeekends: excludeWeekends,
            weekendLength: weekendLength
        )
    }

    public func save(_ configuration: CountdownConfiguration) {
        userDefaults.set(configuration.startDate.isoString, forKey: Keys.startDate)
        userDefaults.set(configuration.totalDays, forKey: Keys.totalDays)
        userDefaults.set(configuration.excludeWeekends, forKey: Keys.excludeWeekends)
        userDefaults.set(configuration.weekendLength, forKey: Keys.weekendLength)
    }
}
