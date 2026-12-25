import Foundation

nonisolated enum ImportFailure: Error, CustomLocalizedStringResourceConvertible {
    case invalid, dates, storage

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .invalid: "天氣或行程資料不完整，請檢查捷徑權限後重新執行。"
        case .dates: "需要從今天起連續七天的預報，請確認時區並重新執行捷徑。"
        case .storage: "無法儲存新資料，請確認裝置有足夠空間。"
        }
    }
}

nonisolated struct Forecast: Codable, Equatable {
    let date: Date
    let condition: String
    let high: Int
    let low: Int
    let rain: Int
}

nonisolated struct Appointment: Codable, Hashable, Identifiable {
    let title: String
    let start: Date
    let end: Date
    // Optional so snapshots and shortcuts made before calendar support still decode.
    var calendar: String? = nil
    var id: Self { self }

    func overlaps(_ day: DateInterval) -> Bool {
        start < day.end && (end > day.start || start == day.start)
    }
}

nonisolated struct Week: Codable, Equatable {
    let started: Date
    let condition: String
    let temperature: Int
    let days: [Forecast]
    let events: [Appointment]
    var receivedCount: Int? = nil

    // Use local day boundaries instead of adding 86,400 seconds across DST.
    static func intervals(from now: Date, calendar: Calendar) -> [DateInterval] {
        let today = calendar.startOfDay(for: now)
        return (0..<7).compactMap { offset in
            calendar.date(byAdding: .day, value: offset, to: today)
                .flatMap { calendar.dateInterval(of: .day, for: $0) }
        }
    }

    private struct Payload: Decodable {
        struct Current: Decodable {
            let condition, temperature: String
        }
        struct Daily: Decodable {
            let date: Date
            let condition, high, low, rain: String
        }
        let started: Date
        let current: Current
        let days: [Daily]
        let eventCount: String
        let events: [Appointment]
    }

    static func parse(_ json: String, now: Date = .now, calendar: Calendar = .current) throws -> Week {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let source = try? decoder.decode(Payload.self, from: Data(json.utf8)),
              Int(source.eventCount) == source.events.count,
              !source.current.condition.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              source.events.allSatisfy({ $0.end >= $0.start }) else { throw ImportFailure.invalid }

        let intervals = intervals(from: now, calendar: calendar)
        guard calendar.isDate(source.started, inSameDayAs: now),
              source.started <= now.addingTimeInterval(60),
              intervals.count == 7, source.days.count == 7 else { throw ImportFailure.dates }

        let days = try zip(source.days.sorted { $0.date < $1.date }, intervals).map { day, span in
            guard calendar.isDate(day.date, inSameDayAs: span.start) else { throw ImportFailure.dates }
            let high = try celsius(day.high)
            let low = try celsius(day.low)
            let raw = try number(day.rain, removing: ["%", "％"])
            let percent = day.rain.contains("%") || day.rain.contains("％") || raw > 1 ? raw : raw * 100
            guard high >= low, (0...100).contains(percent),
                  !day.condition.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            else { throw ImportFailure.invalid }
            return Forecast(date: span.start, condition: day.condition, high: high,
                            low: low, rain: Int(percent.rounded()))
        }
        let range = DateInterval(start: intervals[0].start, end: intervals[6].end)
        let events = Set(source.events.filter { $0.overlaps(range) }).sorted {
            ($0.start, $0.end, $0.title, $0.calendar ?? "") <
            ($1.start, $1.end, $1.title, $1.calendar ?? "")
        }
        return Week(started: source.started, condition: source.current.condition,
                    temperature: try celsius(source.current.temperature), days: days, events: events,
                    receivedCount: source.events.count)
    }

    private static func number(_ text: String, removing units: [String]) throws -> Double {
        var value = text.filter { !$0.isWhitespace }
            .replacingOccurrences(of: "−", with: "-").replacingOccurrences(of: ",", with: ".")
        if let unit = units.first(where: { value.hasSuffix($0) }) {
            value.removeLast(unit.count)
        }
        guard let result = Double(value), result.isFinite else { throw ImportFailure.invalid }
        return result
    }

    private static func celsius(_ text: String) throws -> Int {
        let value = text.uppercased()
        let raw = try number(value, removing: ["°C", "°F", "℃", "℉", "°", "C", "F"])
        let c = value.contains("F") || value.contains("℉") ? (raw - 32) * 5 / 9 : raw
        guard (-120...85).contains(c) else { throw ImportFailure.invalid }
        return Int(c.rounded())
    }
}
