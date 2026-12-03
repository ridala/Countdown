import CountdownCore
import Foundation
import Testing

@Suite("Countdown persistence")
struct CountdownPersistenceTests {
    private static func makeIsolatedDefaults() throws -> (UserDefaults, String) {
        let suiteName = "com.countdown.tests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        return (defaults, suiteName)
    }

    @Test("Default configuration uses today, 50 days, exclude off, and weekend length 2")
    func defaultsOnFreshInstall() throws {
        let (defaults, suiteName) = try Self.makeIsolatedDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let persistence = CountdownPersistence(userDefaults: defaults)
        let today = CivilDate(year: 2026, month: 12, day: 2)
        let loaded = persistence.load(defaultToday: today)

        #expect(loaded.startDate == today)
        #expect(loaded.totalDays == 50)
        #expect(loaded.excludeWeekends == false)
        #expect(loaded.weekendLength == 2)
    }

    @Test("Saved civil start date stays unchanged when reloaded in another time zone")
    func savedCivilStartDateIsTimeZoneInvariant() throws {
        let (defaults, suiteName) = try Self.makeIsolatedDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let persistence = CountdownPersistence(userDefaults: defaults)
        let saved = CountdownConfiguration(
            startDate: CivilDate(year: 2026, month: 11, day: 11),
            totalDays: 50,
            excludeWeekends: true,
            weekendLength: 3
        )
        persistence.save(saved)

        let tokyoTZ = try #require(TimeZone(identifier: "Asia/Tokyo"))
        let laTZ = try #require(TimeZone(identifier: "America/Los_Angeles"))
        let tokyoCalendar = CivilDate.localCalendar(timeZone: tokyoTZ)
        let laCalendar = CivilDate.localCalendar(timeZone: laTZ)

        let reloaded = persistence.load(defaultToday: CivilDate(year: 2026, month: 12, day: 2))
        #expect(reloaded == saved)

        // Converting the saved civil date to local Date in both time zones keeps 2026-11-11.
        let tokyoDate = reloaded.startDate.date(in: tokyoCalendar)
        let laDate = reloaded.startDate.date(in: laCalendar)
        #expect(CivilDate(date: tokyoDate, calendar: tokyoCalendar) == CivilDate(year: 2026, month: 11, day: 11))
        #expect(CivilDate(date: laDate, calendar: laCalendar) == CivilDate(year: 2026, month: 11, day: 11))
    }

    @Test("Corrupted or out-of-range stored values fall back cleanly to valid defaults")
    func invalidStoredValuesFallBackToDefaults() throws {
        let (defaults, suiteName) = try Self.makeIsolatedDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        defaults.set("2026-02-30", forKey: CountdownPersistence.Keys.startDate)
        defaults.set(0, forKey: CountdownPersistence.Keys.totalDays)
        defaults.set(9, forKey: CountdownPersistence.Keys.weekendLength)

        let persistence = CountdownPersistence(userDefaults: defaults)
        let fallbackToday = CivilDate(year: 2026, month: 12, day: 2)
        let loaded = persistence.load(defaultToday: fallbackToday)

        #expect(loaded.startDate == fallbackToday)
        #expect(loaded.totalDays == 50)
        #expect(loaded.excludeWeekends == false)
        #expect(loaded.weekendLength == 2)
    }
}
