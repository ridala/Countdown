import Foundation

public enum InputValidator {
    public static func parseTotalDays(_ raw: String) -> Int? {
        guard let value = parseStrictPositiveInteger(raw),
              CountdownConfiguration.validTotalDaysRange.contains(value)
        else {
            return nil
        }
        return value
    }

    public static func parseWeekendLength(_ raw: String) -> Int? {
        guard let value = parseStrictPositiveInteger(raw),
              CountdownConfiguration.validWeekendLengthRange.contains(value)
        else {
            return nil
        }
        return value
    }

    private static func parseStrictPositiveInteger(_ raw: String) -> Int? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              trimmed.allSatisfy({ $0.isASCII && $0.isWholeNumber }),
              let value = Int(trimmed),
              value > 0
        else {
            return nil
        }
        return value
    }
}
