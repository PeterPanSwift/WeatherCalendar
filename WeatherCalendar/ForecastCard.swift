import SwiftUI

struct ForecastCard: View {
    let date: Date
    let isToday: Bool
    let forecast: Forecast?
    let current: Int?
    let condition: String?
    let effectsEnabled: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        let symbol = WeatherSymbol(condition ?? "")
        let reading = WeatherReading(date: date, isToday: isToday, forecast: forecast,
                                     current: current, symbol: condition == nil ? nil : symbol)
        let stacked = size.isAccessibilitySize
        VStack(spacing: 0) {
            ZStack(alignment: .leading) {
                Color.clear.aspectRatio(2, contentMode: .fit)
                if !stacked {
                    reading
                        .dynamicTypeSize(...DynamicTypeSize.xLarge)
                        .padding(.trailing, 5)
                }
            }
            .background(alignment: .bottom) {
                Image(symbol.wet ? .rain : .meadow)
                    .resizable().scaledToFit()
                    .animation(reduceMotion ? nil : .easeInOut(duration: 0.45), value: symbol.wet)
                    .overlay {
                        if effectsEnabled { SkyEffects(symbol: symbol.name) }
                    }
            }
            .background(Color.sky)
            .overlay(alignment: .bottomTrailing) {
                if effectsEnabled && !reduceMotion {
                    FoxHearts().aspectRatio(2, contentMode: .fit)
                }
            }
            .clipped()
            if stacked {
                reading
                    .background(Color.sky)
            }
            if let forecast {
                let daily = WeatherSymbol(forecast.condition)
                if current != nil, daily.title != symbol.title {
                    Label("今日預報  ·  \(daily.title)", systemImage: daily.name)
                        .symbolRenderingMode(.multicolor)
                        .font(.subheadline.weight(.medium))
                        .padding(.top, 12)
                }
                Metrics(forecast: forecast)
                    .padding(.vertical, 15).padding(.horizontal, 15)
            } else {
                Text("尚無預報").font(.subheadline).padding()
            }
        }
        .accessibilityElement(children: .combine)
    }
}

private struct WeatherReading: View {
    let date: Date
    let isToday: Bool
    let forecast: Forecast?
    let current: Int?
    let symbol: WeatherSymbol?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            let day = date.formatted(.dateTime.month(.defaultDigits).day().locale(.taiwan))
            let weekday = date.formatted(.dateTime.weekday(.wide).locale(.taiwan))
            Text(isToday ? "今天  \(day)  \(weekday)" : "\(weekday)  ·  \(day)")
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 11).padding(.vertical, 5)
                .background(.white.opacity(0.62), in: Capsule())
            if let current {
                Text("\(current)°")
                    .font(.system(size: size.isAccessibilitySize ? 76 : 65, weight: .bold, design: .rounded))
                    .tracking(-2).monospacedDigit()
                    .contentTransition(reduceMotion ? .identity : .numericText(value: Double(current)))
                    .animation(reduceMotion ? nil : .smooth(duration: 0.45), value: current)
            } else if let forecast {
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text("\(forecast.high)°").font(.system(size: 47, weight: .bold, design: .rounded))
                    Text("/").font(.title2).opacity(0.55)
                    Text("\(forecast.low)°").font(.system(size: 30, weight: .semibold, design: .rounded))
                }
                .lineLimit(1).minimumScaleFactor(0.55)
                .frame(maxWidth: size.isAccessibilitySize ? .infinity : 154, alignment: .leading)
                .accessibilityHidden(true)
            }
            if let symbol {
                Label(symbol.title, systemImage: symbol.name)
                    .symbolRenderingMode(.multicolor)
                    .font(.headline)
                    .frame(maxWidth: size.isAccessibilitySize ? .infinity : 155, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .foregroundStyle(Color.ink)
        .padding(.leading, 20)
        .padding(.trailing, 6)
        .padding(.vertical, 14)
        .padding(.bottom, size.isAccessibilitySize ? 0 : 8)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct Metrics: View {
    let forecast: Forecast
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        let vertical = size.isAccessibilitySize
        let layout = vertical ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 0))
        layout {
            Reading(icon: "arrow.up", tint: .orange, title: "最高", value: "\(forecast.high)°")
            if !vertical { Divider().frame(height: 20) }
            Reading(icon: "arrow.down", tint: .journalBlue, title: "最低", value: "\(forecast.low)°")
            if !vertical { Divider().frame(height: 20) }
            Reading(icon: "drop.fill", tint: .cyan, title: "降雨", value: "\(forecast.rain)%")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("最高 \(forecast.high) 度，最低 \(forecast.low) 度，降雨機率 \(forecast.rain)%")
    }
}

private struct Reading: View {
    let icon: String
    let tint: Color
    let title: String
    let value: String
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        let stacked = size >= .xxLarge && !size.isAccessibilitySize
        HStack(spacing: 4) {
            Image(systemName: icon).foregroundStyle(tint).font(.footnote.bold())
            let layout = stacked ? AnyLayout(VStackLayout(spacing: 2)) : AnyLayout(HStackLayout(spacing: 4))
            layout {
                Text(title).font(.caption.weight(.medium)).foregroundStyle(Color.mutedInk)
                Text(value).font(.subheadline.bold()).monospacedDigit()
            }
        }
        .minimumScaleFactor(0.78)
        .frame(maxWidth: .infinity, alignment: size.isAccessibilitySize ? .leading : .center)
    }
}

struct WeatherSymbol {
    let name: String
    let title: String
    private static let translations = [
        "drizzle": "毛毛雨", "rain": "下雨", "heavy rain": "大雨", "light rain": "小雨",
        "clear": "晴朗", "sunny": "晴朗", "mostly clear": "大致晴朗", "mostly sunny": "大致晴朗",
        "cloudy": "多雲", "mostly cloudy": "大多多雲", "partly cloudy": "局部多雲",
        "thunderstorms": "雷雨", "showers": "陣雨", "foggy": "有霧", "snow": "下雪",
        "windy": "風勢強勁", "overcast": "陰天", "haze": "霾"
    ]
    var wet: Bool { name.contains("rain") || name.contains("drizzle") || name.contains("bolt") }

    init(_ description: String) {
        let text = description.lowercased()
        title = Self.translations[text] ?? description
        func matches(_ words: String...) -> Bool { words.contains { text.contains($0) } }
        if matches("雷", "storm", "thunder") { name = "cloud.bolt.rain.fill" }
        else if matches("雪", "snow", "sleet") { name = "cloud.snow.fill" }
        else if matches("雨", "rain", "shower", "drizzle") { name = "cloud.rain.fill" }
        else if matches("霧", "fog", "haze", "mist") { name = "cloud.fog.fill" }
        else if matches("晴時", "時晴", "局部多雲", "partly", "mostly sunny") { name = "cloud.sun.fill" }
        else if matches("雲", "陰", "cloud", "overcast") { name = "cloud.fill" }
        else if matches("風", "wind") { name = "wind" }
        else { name = "sun.max.fill" }
    }
}
