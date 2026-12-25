import Foundation
import SwiftData

@main
struct WeekTests {
    @MainActor
    static func main() throws {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        let now = try Date("2026-03-07T17:00:00Z", strategy: .iso8601)
        let spans = Week.intervals(from: now, calendar: cal)
        precondition(spans.count == 7 && spans[1].duration == 23 * 3600)
        let days = spans.map {
            ["date": $0.start.ISO8601Format(), "condition": "晴", "high": "77 °F",
             "low": "−2,4°C", "rain": "0.25"]
        }
        let item = ["title": "讀書會 \"A\"\n☀️", "start": "2026-03-08T07:00:00Z", "end": "2026-03-08T10:00:00Z"]
        let full = ["title": "假日", "start": spans[1].start.ISO8601Format(), "end": spans[1].end.ISO8601Format()]
        func payload(_ records: [[String: String]], _ forecasts: [[String: String]], _ seconds: Double = 0) throws -> Week {
            let data = try JSONSerialization.data(withJSONObject: [
                "started": now.addingTimeInterval(seconds).ISO8601Format(),
                "current": ["temperature": "22.4 °C", "condition": "晴朗"],
                "days": forecasts, "events": records, "eventCount": String(records.count)
            ] as [String: Any])
            return try Week.parse(String(decoding: data, as: UTF8.self), now: now.addingTimeInterval(seconds), calendar: cal)
        }

        let week = try payload([item, item, full], days.reversed())
        precondition(week.days[0].rain == 25 && week.days[0].high == 25 && week.days[0].low == -2)
        precondition(week.temperature == 22 && week.events.count == 2)
        precondition(week.events[0].title == item["title"] && week.events[0].overlaps(spans[0]))
        precondition(week.events[0].overlaps(spans[1]) && !week.events[1].overlaps(spans[2]))

        let morning = Appointment(title: "桌球", start: spans[0].start.addingTimeInterval(9 * 3600),
                                  end: spans[0].start.addingTimeInterval(10 * 3600), calendar: " 運動 ")
        let evening = Appointment(title: "瑜珈", start: spans[0].start.addingTimeInterval(18 * 3600),
                                  end: spans[0].start.addingTimeInterval(19 * 3600), calendar: "運動")
        precondition(CalendarTint.preference(for: morning.calendarName).wrappedValue == .calendar)
        precondition(CalendarTint.hex(for: morning.calendarName) == "FF8A00")
        precondition(CalendarTint.hex(for: morning.calendarName) == CalendarTint.hex(for: evening.calendarName))
        precondition(CalendarTint.hex(for: "") == nil)
        precondition(CalendarTint.calendar.color(for: "") == .teal)
        precondition(CalendarTint.pink.color(for: morning.calendarName) == .pink)
        print("PASS — calendar tint, missing source and manual override")

        let container = try ModelContainer(for: SavedWeek.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let query = FetchDescriptor<SavedWeek>()
        try WeekStore.save(week, in: container, now: now)
        try WeekStore.save(week, in: container)
        let saved = try ModelContext(container).fetch(query)
        precondition(saved.count == 1 && saved[0].updated == now && saved[0].week == week)
        var bad = days
        bad[0]["rain"] = "105%"
        var backwards = item
        backwards["end"] = spans[0].start.ISO8601Format()
        for (records, weather) in [([item], bad), ([backwards], days), ([], Array(days.dropLast())), ([], days.dropLast() + [days[0]])] {
            do {
                try WeekStore.save(payload(records, weather, 1), in: container)
                fatalError("Invalid data was accepted")
            } catch is ImportFailure {}
        }
        let retained = try container.mainContext.fetch(query)
        precondition(retained.first?.week == week && retained.first?.updated == now)
        var updated = days
        updated[0]["rain"] = "4%"
        let empty = try payload([], updated, 2)
        try WeekStore.save(empty, in: container)
        try WeekStore.save(week, in: container)
        let result = try ModelContext(container).fetch(query)
        precondition(result.count == 1 && result[0].week == empty && empty.days[0].rain == 4)
        // Two identical holidays on distinct calendars + four timed events
        // today, then 15 more this week. Use synthetic data only.
        func row(_ calendar: String, _ start: Date, _ end: Date, _ title: String) -> [String: String] {
            ["calendar": calendar, "start": start.ISO8601Format(), "end": end.ISO8601Format(), "title": title]
        }
        var rows = ["A", "B"].map { row($0, spans[0].start, spans[0].end, "假日") }
        for minute in [540, 550, 810, 1170] {
            let start = spans[0].start.addingTimeInterval(Double(minute * 60))
            rows.append(row("來源 \(minute)", start, start.addingTimeInterval(3600), "測試"))
        }
        for i in 1...15 {
            let start = spans[1 + i % 6].start.addingTimeInterval(Double(i * 3600))
            rows.append(row("A", start, start.addingTimeInterval(600), "其他"))
        }
        let multi = try payload(rows, days, 3)
        precondition(multi.receivedCount == 21 && multi.events.count == 21)
        let firstDay = multi.events.filter { $0.overlaps(spans[0]) }
        precondition(firstDay.count == 6 && Set(firstDay.compactMap(\.calendar)).count == 6)
        let duplicate = try payload(rows + [rows[0]], days, 4)
        precondition(duplicate.receivedCount == 22 && duplicate.events == multi.events)
        try WeekStore.save(multi, in: container)
        try WeekStore.save(duplicate, in: container)
        let final = try ModelContext(container).fetch(query)
        precondition(final.count == 1 && final[0].week == duplicate)
        // A later import drops only one of the two identically timed holidays.
        let reduced = try payload(rows.filter { $0["calendar"] != "B" }, days, 5)
        try WeekStore.save(reduced, in: container)
        try WeekStore.save(multi, in: container)
        let afterRemoval = try ModelContext(container).fetch(query)
        precondition(afterRemoval.count == 1 && afterRemoval[0].week == reduced)
        let today = reduced.events.filter { $0.overlaps(spans[0]) }
        precondition(reduced.events.count == 20 && today.count == 5)
        precondition(today.filter { $0.title == "假日" }.map(\.calendar) == ["A"])
        print("PASS — weekly 21 → 20, today 6 → 5, older results cannot restore a removed event")
        print("PASS — 21 events, 6 on day one, cross-calendar identity, same-source deduplication")
        print("PASS — seven days, DST, temperatures, rain, overnight and duplicate events, invalid updates, empty calendar and late arrivals")
    }
}
