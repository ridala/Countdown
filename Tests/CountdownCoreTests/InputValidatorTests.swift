import CountdownCore
import Testing

@Suite("Input validator")
struct InputValidatorTests {
    @Test("Valid counted days inputs parse cleanly", arguments: [
        ("1", 1),
        ("50", 50),
        (" 120 ", 120),
        ("100000", 100_000),
    ])
    func validTotalDays(raw: String, expected: Int) {
        #expect(InputValidator.parseTotalDays(raw) == expected)
    }

    @Test("Invalid counted days inputs are rejected", arguments: [
        "",
        "   ",
        "0",
        "-5",
        "12.5",
        "50d",
        "abc",
        "100001",
    ])
    func invalidTotalDays(raw: String) {
        #expect(InputValidator.parseTotalDays(raw) == nil)
    }

    @Test("Valid weekend lengths 1 through 6 parse cleanly", arguments: [
        ("1", 1),
        ("2", 2),
        ("3", 3),
        ("4", 4),
        ("5", 5),
        ("6", 6),
        (" 2 ", 2),
    ])
    func validWeekendLength(raw: String, expected: Int) {
        #expect(InputValidator.parseWeekendLength(raw) == expected)
    }

    @Test("Invalid weekend lengths are rejected", arguments: [
        "",
        "0",
        "7",
        "-1",
        "2.0",
        "two",
    ])
    func invalidWeekendLength(raw: String) {
        #expect(InputValidator.parseWeekendLength(raw) == nil)
    }
}
