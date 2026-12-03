import Foundation

public struct CountdownConfiguration: Equatable, Sendable {
    public static let defaultTotalDays = 50
    public static let defaultExcludeWeekends = false
    public static let defaultWeekendLength = 2
    public static let validTotalDaysRange = 1...100_000
    public static let validWeekendLengthRange = 1...6

    public var startDate: CivilDate
    public var totalDays: Int
    public var excludeWeekends: Bool
    public var weekendLength: Int

    public init(
        startDate: CivilDate,
        totalDays: Int = CountdownConfiguration.defaultTotalDays,
        excludeWeekends: Bool = CountdownConfiguration.defaultExcludeWeekends,
        weekendLength: Int = CountdownConfiguration.defaultWeekendLength
    ) {
        self.startDate = startDate
        self.totalDays = Self.clampedTotalDays(totalDays)
        self.excludeWeekends = excludeWeekends
        self.weekendLength = Self.clampedWeekendLength(weekendLength)
    }

    public static func `default`(today: CivilDate) -> CountdownConfiguration {
        CountdownConfiguration(
            startDate: today,
            totalDays: defaultTotalDays,
            excludeWeekends: defaultExcludeWeekends,
            weekendLength: defaultWeekendLength
        )
    }

    public static func clampedTotalDays(_ value: Int) -> Int {
        min(max(value, validTotalDaysRange.lowerBound), validTotalDaysRange.upperBound)
    }

    public static func clampedWeekendLength(_ value: Int) -> Int {
        min(max(value, validWeekendLengthRange.lowerBound), validWeekendLengthRange.upperBound)
    }
}
