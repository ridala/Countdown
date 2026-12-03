import CountdownCore
import Foundation

@MainActor
enum CountdownDateFormatter {
    static func finishDateString(for civilDate: CivilDate, calendar: Calendar) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.locale = calendar.locale
        formatter.setLocalizedDateFormatFromTemplate("EEEEdMMMyyyy")
        return formatter.string(from: civilDate.noonDate(in: calendar))
    }

    static func shortDateString(for civilDate: CivilDate, calendar: Calendar) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.locale = calendar.locale
        formatter.setLocalizedDateFormatFromTemplate("EEEdMMMyyyy")
        return formatter.string(from: civilDate.noonDate(in: calendar))
    }
}
