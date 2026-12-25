import SwiftUI

struct Agenda: View {
    let span: DateInterval
    let events: [Appointment]
    let isToday: Bool
    let forecast: Forecast?
    @State private var collapsed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let fold = collapsed && !events.isEmpty
        VStack(alignment: .leading, spacing: 0) {
            let heading = HStack(spacing: 8) {
                Image(systemName: "calendar").foregroundStyle(Color.journalBlue)
                Text(isToday ? "今日行程" : "\(span.start.formatted(.dateTime.month(.defaultDigits).day().locale(.taiwan))) 行程").font(.headline)
                if forecast != nil {
                    Text("\(events.count)")
                        .font(.caption.bold()).monospacedDigit()
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .foregroundStyle(Color.journalBlue)
                        .background(Color.journalBlue.opacity(0.1), in: Capsule())
                }
                Spacer(minLength: 0)
                if !events.isEmpty {
                    Image(systemName: "chevron.down")
                        .font(.caption.bold())
                        .rotationEffect(.degrees(fold ? -90 : 0))
                        .foregroundStyle(Color.mutedInk)
                        .frame(width: 28, height: 28)
                        .background(Color.mutedInk.opacity(0.075), in: Circle())
                }
            }
            .padding(.vertical, 15)
            .contentShape(Rectangle())
            if events.isEmpty {
                heading
            } else {
                Button {
                    withAnimation(reduceMotion ? nil : .smooth(duration: 0.32)) {
                        collapsed.toggle()
                    }
                } label: {
                    heading
                }
                .buttonStyle(.plain)
                .accessibilityValue(fold ? "行程已收合" : "行程已展開")
            }
            if !fold {
                VStack(alignment: .leading, spacing: 0) {
                    if events.isEmpty {
                        Text(forecast == nil ? "等待捷徑更新行程" : "這天沒有行程")
                            .font(.subheadline).foregroundStyle(Color.mutedInk)
                            .padding(.bottom, 14)
                    }
                    ForEach(events) { event in
                        AppointmentRow(event: event, span: span)
                    }
                }
                .padding(.bottom, 4)
                .transition(.opacity)
            }
        }
        .padding(.horizontal, 18)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct AppointmentRow: View {
    let event: Appointment
    let span: DateInterval
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage private var tint: CalendarTint

    init(event: Appointment, span: DateInterval) {
        self.event = event
        self.span = span
        _tint = CalendarTint.preference(for: event.calendarName)
    }

    private var times: (start: String, end: String?) {
        if event.start <= span.start && event.end >= span.end { return ("全天", nil) }
        let format = Date.VerbatimFormatStyle(format: "\(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)):\(minute: .twoDigits)",
                                               timeZone: .current, calendar: .current)
        let start = event.start < span.start ? "00:00" : event.start.formatted(format)
        let end = event.end >= span.end ? "24:00" : event.end.formatted(format)
        return (start, start == end ? nil : end)
    }

    var body: some View {
        let time = times
        let stacked = typeSize.isAccessibilitySize
        let layout = stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 5)) : AnyLayout(HStackLayout(spacing: 13))
        VStack(spacing: 0) {
            Divider().opacity(0.55)
            layout {
                let clock = stacked ? AnyLayout(HStackLayout(spacing: 6)) : AnyLayout(VStackLayout(alignment: .leading, spacing: 3))
                clock {
                    Text(time.start).font(.subheadline.weight(.semibold))
                    if let end = time.end {
                        Text(stacked ? "– \(end)" : end).font(.footnote).foregroundStyle(Color.mutedInk)
                    }
                }
                .monospacedDigit()
                .fixedSize(horizontal: !stacked, vertical: true)
                .frame(minWidth: 48, alignment: .leading)
                VStack(alignment: .leading, spacing: 4) {
                    Text(event.title.isEmpty ? "未命名行程" : event.title)
                        .font(.body.weight(.medium))
                    if !event.calendarName.isEmpty {
                        Text(event.calendarName).font(.footnote).foregroundStyle(Color.mutedInk)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 38, alignment: .leading)
                .padding(.leading, 16)
                .overlay(alignment: .leading) {
                    Capsule().fill(tint.color(for: event.calendarName))
                        .frame(width: 4)
                        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: tint)
                }
            }
            .padding(.vertical, 13)
        }
        .accessibilityElement(children: .combine)
    }
}
