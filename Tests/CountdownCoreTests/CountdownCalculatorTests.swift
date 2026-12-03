import CountdownCore
import Foundation
import Testing

@Suite("Countdown calculator")
struct CountdownCalculatorTests {
    private static func makeCalendar(
        timeZoneIdentifier: String = "America/New_York",
        localeIdentifier: String = "en_US_POSIX"
    ) throws -> Calendar {
        let timeZone = try #require(TimeZone(identifier: timeZoneIdentifier))
        return CivilDate.localCalendar(timeZone: timeZone, locale: Locale(identifier: localeIdentifier))
    }

    @Test("11 Nov 2026 plus 50 inclusive calendar days ends Wed 30 Dec 2026 with 28 days left on 2 Dec")
    func promptExampleCalendarDays() throws {
        let calendar = try Self.makeCalendar()
        let config = CountdownConfiguration(
            startDate: CivilDate(year: 2026, month: 11, day: 11),
            totalDays: 50,
            excludeWeekends: false,
            weekendLength: 2
        )
        let today = CivilDate(year: 2026, month: 12, day: 2)

        let snapshot = CountdownCalculator.snapshot(for: config, today: today, calendar: calendar)

        #expect(snapshot.effectiveStartDate == CivilDate(year: 2026, month: 11, day: 11))
        #expect(snapshot.finishDate == CivilDate(year: 2026, month: 12, day: 30))
        #expect(calendar.component(.weekday, from: snapshot.finishDate.noonDate(in: calendar)) == 4) // Wednesday
        #expect(snapshot.remainingDays == 28)
        #expect(snapshot.isCompleted == false)
        #expect(snapshot.menuBarTitle == "28d left")
    }

    @Test("11 Nov 2026 plus 50 inclusive days skipping Sat/Sun ends Tue 19 Jan 2027 with 34 days left on 2 Dec")
    func promptExampleExcludingWeekends() throws {
        let calendar = try Self.makeCalendar()
        let config = CountdownConfiguration(
            startDate: CivilDate(year: 2026, month: 11, day: 11),
            totalDays: 50,
            excludeWeekends: true,
            weekendLength: 2
        )
        let today = CivilDate(year: 2026, month: 12, day: 2)

        let snapshot = CountdownCalculator.snapshot(for: config, today: today, calendar: calendar)

        #expect(snapshot.effectiveStartDate == CivilDate(year: 2026, month: 11, day: 11))
        #expect(snapshot.finishDate == CivilDate(year: 2027, month: 1, day: 19))
        #expect(calendar.component(.weekday, from: snapshot.finishDate.noonDate(in: calendar)) == 3) // Tuesday
        #expect(snapshot.remainingDays == 34)
        #expect(snapshot.isCompleted == false)
        #expect(snapshot.menuBarTitle == "34d left")
        #expect(snapshot.remainingSummaryText == "34 counted days left")
    }

    @Test("Single-day inclusive countdown finishes on the start day and reaches zero on finish day")
    func singleDayInclusiveCountdown() throws {
        let calendar = try Self.makeCalendar()
        let start = CivilDate(year: 2026, month: 11, day: 11)
        let config = CountdownConfiguration(startDate: start, totalDays: 1, excludeWeekends: false)

        let before = CountdownCalculator.snapshot(
            for: config,
            today: CivilDate(year: 2026, month: 11, day: 10),
            calendar: calendar
        )
        #expect(before.finishDate == start)
        #expect(before.remainingDays == 1)
        #expect(before.menuBarTitle == "1d left")

        let onDay = CountdownCalculator.snapshot(for: config, today: start, calendar: calendar)
        #expect(onDay.finishDate == start)
        #expect(onDay.remainingDays == 0)
        #expect(onDay.isCompleted == true)
        #expect(onDay.menuBarTitle == "Done")
    }

    @Test("Custom skipped weekend lengths 1 through 6 skip final N weekdays ending Sunday")
    func customWeekendLengthMapping() throws {
        let calendar = try Self.makeCalendar()
        let expected: [(Int, [String])] = [
            (1, ["Sunday"]),
            (2, ["Saturday", "Sunday"]),
            (3, ["Friday", "Saturday", "Sunday"]),
            (4, ["Thursday", "Friday", "Saturday", "Sunday"]),
            (5, ["Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]),
            (6, ["Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]),
        ]

        for (length, names) in expected {
            let actual = CountdownCalculator.skippedWeekdayNames(weekendLength: length, calendar: calendar)
            #expect(actual == names)
        }
    }

    @Test("Custom weekend lengths compute exact finish date and match day-by-day counting", arguments: [1, 2, 3, 4, 5, 6])
    func customWeekendLengthMatchesDayByDay(weekendLength: Int) throws {
        let calendar = try Self.makeCalendar()
        let start = CivilDate(year: 2026, month: 11, day: 13) // Friday
        let totalDays = 17
        let config = CountdownConfiguration(
            startDate: start,
            totalDays: totalDays,
            excludeWeekends: true,
            weekendLength: weekendLength
        )

        // Brute-force reference calculation for independent verification.
        var cursor = start
        while CountdownCalculator.isSkipped(cursor, excludeWeekends: true, weekendLength: weekendLength, calendar: calendar) {
            cursor = CountdownCalculator.addingDays(1, to: cursor, in: calendar)
        }
        let expectedEffectiveStart = cursor
        var eligibleCount = 1
        while eligibleCount < totalDays {
            cursor = CountdownCalculator.addingDays(1, to: cursor, in: calendar)
            if !CountdownCalculator.isSkipped(cursor, excludeWeekends: true, weekendLength: weekendLength, calendar: calendar) {
                eligibleCount += 1
            }
        }
        let expectedFinish = cursor

        let today = CivilDate(year: 2026, month: 11, day: 25)
        var expectedRemaining = 0
        if today < expectedEffectiveStart {
            expectedRemaining = totalDays
        } else if today < expectedFinish {
            var day = CountdownCalculator.addingDays(1, to: today, in: calendar)
            while day <= expectedFinish {
                if !CountdownCalculator.isSkipped(day, excludeWeekends: true, weekendLength: weekendLength, calendar: calendar) {
                    expectedRemaining += 1
                }
                day = CountdownCalculator.addingDays(1, to: day, in: calendar)
            }
        }

        let snapshot = CountdownCalculator.snapshot(for: config, today: today, calendar: calendar)
        #expect(snapshot.effectiveStartDate == expectedEffectiveStart)
        #expect(snapshot.finishDate == expectedFinish)
        #expect(snapshot.remainingDays == expectedRemaining)
    }

    @Test("Skipped start date advances to the next eligible day and shows full total before it")
    func skippedStartDateBehavior() throws {
        let calendar = try Self.makeCalendar()
        // Saturday, 14 Nov 2026 with Sat/Sun skipped -> effective start is Monday, 16 Nov 2026.
        let config = CountdownConfiguration(
            startDate: CivilDate(year: 2026, month: 11, day: 14),
            totalDays: 5,
            excludeWeekends: true,
            weekendLength: 2
        )

        let onEnteredSaturday = CountdownCalculator.snapshot(
            for: config,
            today: CivilDate(year: 2026, month: 11, day: 14),
            calendar: calendar
        )
        #expect(onEnteredSaturday.effectiveStartDate == CivilDate(year: 2026, month: 11, day: 16))
        #expect(onEnteredSaturday.finishDate == CivilDate(year: 2026, month: 11, day: 20))
        #expect(onEnteredSaturday.startWasShifted == true)
        #expect(onEnteredSaturday.isBeforeStart == true)
        #expect(onEnteredSaturday.remainingDays == 5)

        let onSundayBeforeStart = CountdownCalculator.snapshot(
            for: config,
            today: CivilDate(year: 2026, month: 11, day: 15),
            calendar: calendar
        )
        #expect(onSundayBeforeStart.remainingDays == 5)

        let onFirstEligibleMonday = CountdownCalculator.snapshot(
            for: config,
            today: CivilDate(year: 2026, month: 11, day: 16),
            calendar: calendar
        )
        #expect(onFirstEligibleMonday.remainingDays == 4)

        let onFinishFriday = CountdownCalculator.snapshot(
            for: config,
            today: CivilDate(year: 2026, month: 11, day: 20),
            calendar: calendar
        )
        #expect(onFinishFriday.remainingDays == 0)
        #expect(onFinishFriday.isCompleted == true)
        #expect(onFinishFriday.menuBarTitle == "Done")

        let afterFinish = CountdownCalculator.snapshot(
            for: config,
            today: CivilDate(year: 2026, month: 11, day: 25),
            calendar: calendar
        )
        #expect(afterFinish.remainingDays == 0)
        #expect(afterFinish.isCompleted == true)
    }

    @Test("Remaining days before start, mid-countdown on skipped weekend, and on finish day")
    func remainingDaysLifecycle() throws {
        let calendar = try Self.makeCalendar()
        let config = CountdownConfiguration(
            startDate: CivilDate(year: 2026, month: 11, day: 16), // Monday
            totalDays: 8,
            excludeWeekends: true,
            weekendLength: 2
        )
        // Eligible days: Mon 16 (1), Tue 17 (2), Wed 18 (3), Thu 19 (4), Fri 20 (5),
        // Mon 23 (6), Tue 24 (7), Wed 25 (8).

        let weekBefore = CountdownCalculator.snapshot(
            for: config,
            today: CivilDate(year: 2026, month: 11, day: 9),
            calendar: calendar
        )
        #expect(weekBefore.finishDate == CivilDate(year: 2026, month: 11, day: 25))
        #expect(weekBefore.remainingDays == 8)

        let onFriday = CountdownCalculator.snapshot(
            for: config,
            today: CivilDate(year: 2026, month: 11, day: 20),
            calendar: calendar
        )
        let onSaturday = CountdownCalculator.snapshot(
            for: config,
            today: CivilDate(year: 2026, month: 11, day: 21),
            calendar: calendar
        )
        let onSunday = CountdownCalculator.snapshot(
            for: config,
            today: CivilDate(year: 2026, month: 11, day: 22),
            calendar: calendar
        )
        let onMonday = CountdownCalculator.snapshot(
            for: config,
            today: CivilDate(year: 2026, month: 11, day: 23),
            calendar: calendar
        )

        #expect(onFriday.remainingDays == 3)
        #expect(onSaturday.remainingDays == 3)
        #expect(onSunday.remainingDays == 3)
        #expect(onMonday.remainingDays == 2)
    }

    @Test("Date-only math stays exact across DST spring-forward, fall-back, and midnight transitions")
    func dstTransitionsDoNotDriftDates() throws {
        // Spring forward in America/New_York: Sunday, 8 Mar 2026 (23-hour day).
        let nyCalendar = try Self.makeCalendar(timeZoneIdentifier: "America/New_York")
        let springConfig = CountdownConfiguration(
            startDate: CivilDate(year: 2026, month: 3, day: 6),
            totalDays: 5,
            excludeWeekends: false
        )
        let springSnapshot = CountdownCalculator.snapshot(
            for: springConfig,
            today: CivilDate(year: 2026, month: 3, day: 7),
            calendar: nyCalendar
        )
        #expect(springSnapshot.finishDate == CivilDate(year: 2026, month: 3, day: 10))
        #expect(springSnapshot.remainingDays == 3)

        // Fall back in America/New_York: Sunday, 1 Nov 2026 (25-hour day).
        let fallConfig = CountdownConfiguration(
            startDate: CivilDate(year: 2026, month: 10, day: 30),
            totalDays: 5,
            excludeWeekends: false
        )
        let fallSnapshot = CountdownCalculator.snapshot(
            for: fallConfig,
            today: CivilDate(year: 2026, month: 10, day: 31),
            calendar: nyCalendar
        )
        #expect(fallSnapshot.finishDate == CivilDate(year: 2026, month: 11, day: 3))
        #expect(fallSnapshot.remainingDays == 3)

        // Midnight DST spring-forward in America/Havana: Sunday, 8 Mar 2026 (00:00 jumps to 01:00).
        let havanaCalendar = try Self.makeCalendar(timeZoneIdentifier: "America/Havana")
        let havanaConfig = CountdownConfiguration(
            startDate: CivilDate(year: 2026, month: 3, day: 7),
            totalDays: 4,
            excludeWeekends: false
        )
        let havanaSnapshot = CountdownCalculator.snapshot(
            for: havanaConfig,
            today: CivilDate(year: 2026, month: 3, day: 8),
            calendar: havanaCalendar
        )
        #expect(havanaSnapshot.finishDate == CivilDate(year: 2026, month: 3, day: 10))
        #expect(havanaSnapshot.remainingDays == 2)

        // Next local midnight across fall-back day resolves to the next civil day, not 24 hours later.
        let oct31Afternoon = try #require(
            nyCalendar.date(from: DateComponents(year: 2026, month: 10, day: 31, hour: 15, minute: 30))
        )
        let nextMidnight = CountdownCalculator.nextLocalMidnight(after: oct31Afternoon, calendar: nyCalendar)
        #expect(CivilDate(date: nextMidnight, calendar: nyCalendar) == CivilDate(year: 2026, month: 11, day: 1))
        #expect(nyCalendar.component(.hour, from: nextMidnight) == 0)
    }
}
