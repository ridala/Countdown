import AppKit
import CountdownCore
import SwiftUI

struct CountdownPopoverView: View {
    private enum Field: Hashable {
        case totalDays
        case weekendLength
    }

    @ObservedObject var store: CountdownStore
    @FocusState private var focusedField: Field?
    @State private var showsCalendar = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            finishSummarySection

            Divider()

            controlsSection

            Divider()

            footerSection
        }
        .padding(18)
        .frame(width: 312)
        .fixedSize(horizontal: false, vertical: true)
        .environment(\.calendar, store.calendar)
        .environment(\.timeZone, store.calendar.timeZone)
        .onAppear {
            store.refreshForCurrentDate()
        }
        .onChange(of: focusedField) { newFocus in
            if newFocus != .totalDays {
                store.submitTotalDaysInput()
            }
            if newFocus != .weekendLength && store.configuration.excludeWeekends {
                store.submitWeekendLengthInput()
            }
        }
    }

    private var finishSummarySection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(store.snapshot.isCompleted ? "Completed" : "Finish Date")
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)

            Text(
                CountdownDateFormatter.finishDateString(
                    for: store.snapshot.finishDate,
                    calendar: store.calendar
                )
            )
            .font(.title3.weight(.semibold))
            .foregroundStyle(.primary)
            .fixedSize(horizontal: false, vertical: true)
            .textSelection(.enabled)

            HStack(spacing: 6) {
                if store.snapshot.isCompleted {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.secondary)
                        .imageScale(.small)
                }
                Text(store.snapshot.remainingSummaryText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }

            if store.snapshot.startWasShifted {
                let effectiveStartText = CountdownDateFormatter.shortDateString(
                    for: store.snapshot.effectiveStartDate,
                    calendar: store.calendar
                )
                Text("Counts from \(effectiveStartText)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else if store.snapshot.isBeforeStart {
                let startText = CountdownDateFormatter.shortDateString(
                    for: store.snapshot.effectiveStartDate,
                    calendar: store.calendar
                )
                Text("Starts \(startText)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var controlsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            startDateSection

            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .center) {
                    Text("Counted days")
                    Spacer()
                    TextField("50", text: totalDaysBinding)
                        .accessibilityLabel("Counted days")
                        .textFieldStyle(.roundedBorder)
                        .multilineTextAlignment(.trailing)
                        .monospacedDigit()
                        .frame(width: 78)
                        .focused($focusedField, equals: .totalDays)
                        .onSubmit {
                            store.submitTotalDaysInput()
                        }
                }

                if let error = store.totalDaysError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Toggle("Exclude weekends", isOn: excludeWeekendsBinding)
                .toggleStyle(.checkbox)

            if store.configuration.excludeWeekends {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .center, spacing: 6) {
                        Text("Weekend length")
                        Spacer()
                        TextField("2", text: weekendLengthBinding)
                            .accessibilityLabel("Weekend length")
                            .textFieldStyle(.roundedBorder)
                            .multilineTextAlignment(.trailing)
                            .monospacedDigit()
                            .frame(width: 48)
                            .focused($focusedField, equals: .weekendLength)
                            .onSubmit {
                                store.submitWeekendLengthInput()
                            }
                        Text(store.configuration.weekendLength == 1 ? "day" : "days")
                            .foregroundStyle(.secondary)
                    }

                    if let error = store.weekendLengthError {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.red)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Text(store.snapshot.skippedWeekdaysHelperText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.leading, 18)
            }
        }
    }

    private var startDateSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Text("Start date")
                Spacer()

                DatePicker("Start date", selection: startDateBinding, displayedComponents: .date)
                    .labelsHidden()
                    .datePickerStyle(.field)
                    .fixedSize()

                Button {
                    showsCalendar.toggle()
                } label: {
                    Image(systemName: showsCalendar ? "calendar.badge.minus" : "calendar")
                }
                .accessibilityLabel(showsCalendar ? "Hide calendar" : "Show calendar")
                .help(showsCalendar ? "Hide calendar" : "Show calendar")
            }

            if showsCalendar {
                DatePicker("Start date calendar", selection: startDateBinding, displayedComponents: .date)
                    .labelsHidden()
                    .datePickerStyle(.graphical)
                    .controlSize(.large)
                    .fixedSize()
                    .frame(maxWidth: .infinity)
                    .padding(8)
                    .background(
                        .quaternary.opacity(0.5),
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                    )
            }
        }
    }

    private var footerSection: some View {
        HStack {
            Button("Quit Countdown") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q", modifiers: .command)

            Spacer()

            Button("Apply") {
                store.submitTotalDaysInput()
                if store.configuration.excludeWeekends {
                    store.submitWeekendLengthInput()
                }
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private var startDateBinding: Binding<Date> {
        Binding(
            get: {
                store.configuration.startDate.date(in: store.calendar)
            },
            set: { newDate in
                let civilDate = CivilDate(date: newDate, calendar: store.calendar)
                store.setStartDate(civilDate)
            }
        )
    }

    private var totalDaysBinding: Binding<String> {
        Binding(
            get: { store.totalDaysInput },
            set: { store.updateTotalDaysInput($0) }
        )
    }

    private var excludeWeekendsBinding: Binding<Bool> {
        Binding(
            get: { store.configuration.excludeWeekends },
            set: { store.setExcludeWeekends($0) }
        )
    }

    private var weekendLengthBinding: Binding<String> {
        Binding(
            get: { store.weekendLengthInput },
            set: { store.updateWeekendLengthInput($0) }
        )
    }
}
