import CountdownCore
import Foundation
import os

@MainActor
final class CountdownStore: ObservableObject {
    @Published private(set) var configuration: CountdownConfiguration
    @Published private(set) var calendar: Calendar
    @Published private(set) var snapshot: CountdownSnapshot

    @Published var totalDaysInput: String
    @Published private(set) var totalDaysError: String?

    @Published var weekendLengthInput: String
    @Published private(set) var weekendLengthError: String?

    private let persistence: CountdownPersistence
    private let nowProvider: () -> Date
    private var clockObserver: SystemClockObserver?
    private let logger = Logger(subsystem: "com.countdown.app", category: "CountdownStore")

    init(
        persistence: CountdownPersistence = CountdownPersistence(),
        nowProvider: @escaping () -> Date = Date.init
    ) {
        self.persistence = persistence
        self.nowProvider = nowProvider

        let currentCalendar = CivilDate.localCalendar()
        let today = CivilDate(date: nowProvider(), calendar: currentCalendar)
        let loaded = persistence.load(defaultToday: today)

        self.calendar = currentCalendar
        self.configuration = loaded
        self.snapshot = CountdownCalculator.snapshot(
            for: loaded,
            today: today,
            calendar: currentCalendar
        )
        self.totalDaysInput = String(loaded.totalDays)
        self.weekendLengthInput = String(loaded.weekendLength)

        persistence.save(loaded)

        let observer = SystemClockObserver { [weak self] in
            self?.refreshForCurrentDate()
        }
        self.clockObserver = observer
        observer.start(calendar: currentCalendar, now: nowProvider())
    }

    func setStartDate(_ civilDate: CivilDate) {
        guard configuration.startDate != civilDate else { return }
        configuration.startDate = civilDate
        persistAndRecalculate()
    }

    func setExcludeWeekends(_ excludeWeekends: Bool) {
        guard configuration.excludeWeekends != excludeWeekends else { return }
        if !excludeWeekends {
            commitOrRevertWeekendLengthInput()
        }
        configuration.excludeWeekends = excludeWeekends
        persistAndRecalculate()
    }

    func updateTotalDaysInput(_ rawValue: String) {
        totalDaysInput = rawValue
        totalDaysError = nil
    }

    func submitTotalDaysInput() {
        if let parsed = InputValidator.parseTotalDays(totalDaysInput) {
            totalDaysError = nil
            totalDaysInput = String(parsed)
            if configuration.totalDays != parsed {
                configuration.totalDays = parsed
                persistAndRecalculate()
            }
        } else {
            totalDaysError = "Enter a whole number from 1 to 100,000."
        }
    }

    func commitOrRevertTotalDaysInput() {
        submitTotalDaysInput()
        if totalDaysError != nil {
            totalDaysInput = String(configuration.totalDays)
            totalDaysError = nil
        }
    }

    func updateWeekendLengthInput(_ rawValue: String) {
        weekendLengthInput = rawValue
        weekendLengthError = nil
    }

    func submitWeekendLengthInput() {
        if let parsed = InputValidator.parseWeekendLength(weekendLengthInput) {
            weekendLengthError = nil
            weekendLengthInput = String(parsed)
            if configuration.weekendLength != parsed {
                configuration.weekendLength = parsed
                persistAndRecalculate()
            }
        } else {
            weekendLengthError = "Enter a whole number from 1 to 6."
        }
    }

    func commitOrRevertWeekendLengthInput() {
        submitWeekendLengthInput()
        if weekendLengthError != nil {
            weekendLengthInput = String(configuration.weekendLength)
            weekendLengthError = nil
        }
    }

    func commitOrRevertAllInputs() {
        commitOrRevertTotalDaysInput()
        commitOrRevertWeekendLengthInput()
    }

    func refreshForCurrentDate() {
        let now = nowProvider()
        let freshCalendar = CivilDate.localCalendar()
        let today = CivilDate(date: now, calendar: freshCalendar)

        calendar = freshCalendar
        snapshot = CountdownCalculator.snapshot(
            for: configuration,
            today: today,
            calendar: freshCalendar
        )
        clockObserver?.rescheduleMidnightTimer(calendar: freshCalendar, now: now)
        logger.debug("Refreshed countdown for \(today.isoString, privacy: .public); remaining=\(self.snapshot.remainingDays)")
    }

    private func persistAndRecalculate() {
        persistence.save(configuration)
        let today = CivilDate(date: nowProvider(), calendar: calendar)
        snapshot = CountdownCalculator.snapshot(
            for: configuration,
            today: today,
            calendar: calendar
        )
    }
}
