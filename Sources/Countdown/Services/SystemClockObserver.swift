import AppKit
import CountdownCore
import Foundation

@MainActor
final class SystemClockObserver {
    private let onRefresh: @MainActor () -> Void
    private var defaultCenterTokens: [NSObjectProtocol] = []
    private var workspaceCenterTokens: [NSObjectProtocol] = []
    private var midnightTimer: Timer?

    init(onRefresh: @escaping @MainActor () -> Void) {
        self.onRefresh = onRefresh
    }

    func start(calendar: Calendar, now: Date = Date()) {
        stop()

        let defaultNames: [Notification.Name] = [
            .NSCalendarDayChanged,
            .NSSystemClockDidChange,
            .NSSystemTimeZoneDidChange,
        ]
        for name in defaultNames {
            let token = NotificationCenter.default.addObserver(
                forName: name,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.onRefresh()
                }
            }
            defaultCenterTokens.append(token)
        }

        let wakeToken = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.onRefresh()
            }
        }
        workspaceCenterTokens.append(wakeToken)

        rescheduleMidnightTimer(calendar: calendar, now: now)
    }

    func rescheduleMidnightTimer(calendar: Calendar, now: Date = Date()) {
        midnightTimer?.invalidate()
        midnightTimer = nil

        let nextMidnight = CountdownCalculator.nextLocalMidnight(after: now, calendar: calendar)
        // Fire one second past local midnight so the system clock is unambiguously on the new day.
        let interval = max(1.0, nextMidnight.timeIntervalSince(now) + 1.0)
        let timer = Timer(timeInterval: interval, repeats: false) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.onRefresh()
            }
        }
        timer.tolerance = 1.0
        RunLoop.main.add(timer, forMode: .common)
        midnightTimer = timer
    }

    func stop() {
        midnightTimer?.invalidate()
        midnightTimer = nil

        for token in defaultCenterTokens {
            NotificationCenter.default.removeObserver(token)
        }
        defaultCenterTokens.removeAll()

        for token in workspaceCenterTokens {
            NSWorkspace.shared.notificationCenter.removeObserver(token)
        }
        workspaceCenterTokens.removeAll()
    }
}
