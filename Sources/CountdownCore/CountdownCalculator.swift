import Foundation

public enum CountdownCalculator {
    /// Returns Foundation weekday indices (1 = Sunday ... 7 = Saturday) for the final N
    /// consecutive weekdays ending Sunday, ordered chronologically toward Sunday.
    public static func skippedWeekdays(weekendLength: Int) -> [Int] {
        let count = CountdownConfiguration.clampedWeekendLength(weekendLength)
        let isoStart = 8 - count
        return (isoStart...7).map { isoDay in
            isoDay == 7 ? 1 : isoDay + 1
        }
    }

    public static func skippedWeekdayNames(weekendLength: Int, calendar: Calendar) -> [String] {
        let symbols = calendar.weekdaySymbols
        return skippedWeekdays(weekendLength: weekendLength).compactMap { weekday in
            let index = weekday - 1
            guard symbols.indices.contains(index) else { return nil }
            return symbols[index]
        }
    }

    public static func isSkipped(
        _ date: CivilDate,
        excludeWeekends: Bool,
        weekendLength: Int,
        calendar: Calendar
    ) -> Bool {
        guard excludeWeekends else { return false }
        let clampedLength = CountdownConfiguration.clampedWeekendLength(weekendLength)
        let weekday = calendar.component(.weekday, from: date.noonDate(in: calendar))
        let isoWeekday = weekday == 1 ? 7 : weekday - 1
        return isoWeekday >= (8 - clampedLength)
    }

    public static func addingDays(
        _ days: Int,
        to date: CivilDate,
        in calendar: Calendar
    ) -> CivilDate {
        guard days != 0 else { return date }
        let anchor = date.noonDate(in: calendar)
        guard let target = calendar.date(byAdding: .day, value: days, to: anchor) else {
            return date
        }
        return CivilDate(date: target, calendar: calendar)
    }

    public static func calendarDaysBetween(
        _ start: CivilDate,
        and end: CivilDate,
        in calendar: Calendar
    ) -> Int {
        let startComponents = DateComponents(year: start.year, month: start.month, day: start.day)
        let endComponents = DateComponents(year: end.year, month: end.month, day: end.day)
        return calendar.dateComponents([.day], from: startComponents, to: endComponents).day ?? 0
    }

    public static func effectiveStartDate(
        for configuration: CountdownConfiguration,
        calendar: Calendar
    ) -> CivilDate {
        guard configuration.excludeWeekends else {
            return configuration.startDate
        }
        var candidate = configuration.startDate
        while isSkipped(
            candidate,
            excludeWeekends: true,
            weekendLength: configuration.weekendLength,
            calendar: calendar
        ) {
            candidate = addingDays(1, to: candidate, in: calendar)
        }
        return candidate
    }

    public static func finishDate(
        for configuration: CountdownConfiguration,
        calendar: Calendar
    ) -> CivilDate {
        let effectiveStart = effectiveStartDate(for: configuration, calendar: calendar)
        let stepsNeeded = configuration.totalDays - 1
        guard stepsNeeded > 0 else {
            return effectiveStart
        }

        if !configuration.excludeWeekends {
            return addingDays(stepsNeeded, to: effectiveStart, in: calendar)
        }

        let eligiblePerWeek = 7 - configuration.weekendLength
        let fullWeeks = stepsNeeded / eligiblePerWeek
        let extraEligibleDays = stepsNeeded % eligiblePerWeek

        var cursor = addingDays(fullWeeks * 7, to: effectiveStart, in: calendar)
        var addedEligibleDays = 0
        while addedEligibleDays < extraEligibleDays {
            cursor = addingDays(1, to: cursor, in: calendar)
            if !isSkipped(
                cursor,
                excludeWeekends: true,
                weekendLength: configuration.weekendLength,
                calendar: calendar
            ) {
                addedEligibleDays += 1
            }
        }
        return cursor
    }

    public static func remainingDays(
        for configuration: CountdownConfiguration,
        effectiveStart: CivilDate,
        finishDate: CivilDate,
        today: CivilDate,
        calendar: Calendar
    ) -> Int {
        if today < effectiveStart {
            return configuration.totalDays
        }
        if today >= finishDate {
            return 0
        }

        let rangeStart = addingDays(1, to: today, in: calendar)
        let totalCalendarDays = calendarDaysBetween(rangeStart, and: finishDate, in: calendar) + 1
        guard totalCalendarDays > 0 else { return 0 }

        if !configuration.excludeWeekends {
            return totalCalendarDays
        }

        let eligiblePerWeek = 7 - configuration.weekendLength
        let fullWeeks = totalCalendarDays / 7
        let remainderDays = totalCalendarDays % 7
        let tailStart = addingDays(fullWeeks * 7, to: rangeStart, in: calendar)

        var eligibleInRemainder = 0
        for offset in 0..<remainderDays {
            let day = addingDays(offset, to: tailStart, in: calendar)
            if !isSkipped(
                day,
                excludeWeekends: true,
                weekendLength: configuration.weekendLength,
                calendar: calendar
            ) {
                eligibleInRemainder += 1
            }
        }

        return fullWeeks * eligiblePerWeek + eligibleInRemainder
    }

    public static func snapshot(
        for configuration: CountdownConfiguration,
        today: CivilDate,
        calendar: Calendar
    ) -> CountdownSnapshot {
        let effectiveStart = effectiveStartDate(for: configuration, calendar: calendar)
        let finish = finishDate(for: configuration, calendar: calendar)
        let remaining = remainingDays(
            for: configuration,
            effectiveStart: effectiveStart,
            finishDate: finish,
            today: today,
            calendar: calendar
        )
        let skippedNames = skippedWeekdayNames(
            weekendLength: configuration.weekendLength,
            calendar: calendar
        )

        return CountdownSnapshot(
            startDate: configuration.startDate,
            effectiveStartDate: effectiveStart,
            finishDate: finish,
            today: today,
            totalDays: configuration.totalDays,
            remainingDays: remaining,
            excludeWeekends: configuration.excludeWeekends,
            weekendLength: configuration.weekendLength,
            skippedWeekdayNames: skippedNames
        )
    }

    public static func nextLocalMidnight(after now: Date, calendar: Calendar) -> Date {
        let todayStart = calendar.startOfDay(for: now)
        if let tomorrowStart = calendar.date(byAdding: .day, value: 1, to: todayStart),
           tomorrowStart > now {
            return tomorrowStart
        }
        if let nextMatch = calendar.nextDate(
            after: now,
            matching: DateComponents(hour: 0, minute: 0, second: 0),
            matchingPolicy: .nextTime
        ) {
            return nextMatch
        }
        return now.addingTimeInterval(3600)
    }
}
