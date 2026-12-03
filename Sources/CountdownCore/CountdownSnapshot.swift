import Foundation

public struct CountdownSnapshot: Equatable, Sendable {
    public let startDate: CivilDate
    public let effectiveStartDate: CivilDate
    public let finishDate: CivilDate
    public let today: CivilDate
    public let totalDays: Int
    public let remainingDays: Int
    public let excludeWeekends: Bool
    public let weekendLength: Int
    public let skippedWeekdayNames: [String]

    public init(
        startDate: CivilDate,
        effectiveStartDate: CivilDate,
        finishDate: CivilDate,
        today: CivilDate,
        totalDays: Int,
        remainingDays: Int,
        excludeWeekends: Bool,
        weekendLength: Int,
        skippedWeekdayNames: [String]
    ) {
        self.startDate = startDate
        self.effectiveStartDate = effectiveStartDate
        self.finishDate = finishDate
        self.today = today
        self.totalDays = totalDays
        self.remainingDays = remainingDays
        self.excludeWeekends = excludeWeekends
        self.weekendLength = weekendLength
        self.skippedWeekdayNames = skippedWeekdayNames
    }

    public var isCompleted: Bool {
        remainingDays == 0
    }

    public var isBeforeStart: Bool {
        today < effectiveStartDate
    }

    public var startWasShifted: Bool {
        effectiveStartDate > startDate
    }

    public var menuBarTitle: String {
        if isCompleted {
            return "Done"
        }
        return "\(remainingDays)d left"
    }

    public var menuBarAccessibilityLabel: String {
        if isCompleted {
            return "Countdown complete"
        }
        let unit = remainingDays == 1 ? "day" : "days"
        return "Countdown: \(remainingDays) \(unit) left"
    }

    public var remainingSummaryText: String {
        if isCompleted {
            return "Completed"
        }
        if excludeWeekends {
            let unit = remainingDays == 1 ? "counted day" : "counted days"
            return "\(remainingDays) \(unit) left"
        }
        let unit = remainingDays == 1 ? "day" : "days"
        return "\(remainingDays) \(unit) left"
    }

    public var skippedWeekdaysHelperText: String {
        "Skips \(skippedWeekdayNames.joined(separator: ", "))"
    }
}
