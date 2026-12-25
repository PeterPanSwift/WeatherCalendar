import SwiftUI
import SwiftData

struct ContentView: View {
    @Query private var snapshots: [SavedWeek]
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showGuide = false
    @State private var preview = false
    @State private var today = Calendar.current.startOfDay(for: .now)

    var body: some View {
        let saved = snapshots.first
        let week = saved?.week
        ScrollView {
            VStack(spacing: 16) {
                JournalHeading(updated: saved?.updated, showGuide: $showGuide, preview: $preview)
                if let week {
                    WeekView(week: week, today: today, effectsEnabled: !showGuide)
                } else if preview {
                    WeekView(week: .example(today), today: today, effectsEnabled: !showGuide)
                } else {
                    WelcomeView(showGuide: $showGuide, preview: $preview)
                }
            }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.28), value: preview)
            .frame(maxWidth: 610)
            .padding(.horizontal, 16)
            .padding(.vertical, 18)
            .frame(maxWidth: .infinity)
        }
        .background {
            LinearGradient(colors: [.skyWash, .paper, .paper], startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()
        }
        .foregroundStyle(Color.journalInk)
        .fontDesign(.rounded)
        .sheet(isPresented: $showGuide) { GuideView() }
        .onChange(of: phase) {
            if phase == .active { today = Calendar.current.startOfDay(for: .now) }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            today = Calendar.current.startOfDay(for: .now)
        }
    }
}

extension Locale {
    static let taiwan = Locale(identifier: "zh_Hant_TW")
}

private struct JournalHeading: View {
    let updated: Date?
    @Binding var showGuide: Bool
    @Binding var preview: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var size
    @State private var turn = 0.0

    var body: some View {
        let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
        layout {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text("晴日手帳").font(.largeTitle.bold()).tracking(0.8)
                        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                        .accessibilityAddTraits(.isHeader)
                    Image(systemName: "sun.max.fill")
                        .font(.title2.weight(.medium))
                        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                        .foregroundStyle(.orange.gradient)
                        .rotationEffect(.degrees(15 + turn))
                        .accessibilityHidden(true)
                }
                if let updated {
                    Label {
                        Text("最後更新  \(updated.formatted(.dateTime.month(.defaultDigits).day().hour().minute().locale(.taiwan)))")
                            .contentTransition(.numericText())
                    } icon: {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .rotationEffect(.degrees(turn))
                    }
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Color.mutedInk)
                } else {
                    Text(preview ? "範例預覽 · 未使用個人資料" : "七天天氣與行程")
                        .font(.subheadline).foregroundStyle(Color.mutedInk)
                }
            }
            if !size.isAccessibilitySize { Spacer(minLength: 0) }
            if preview && updated == nil {
                Button("結束預覽") { preview = false }
                    .buttonStyle(.bordered).buttonBorderShape(.capsule)
            } else {
                Button("捷徑設定", systemImage: "gearshape") { showGuide = true }
                    .labelStyle(.iconOnly)
                    .font(.title3.weight(.medium))
                    .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                    .foregroundStyle(Color.journalInk)
                    .frame(width: 46, height: 46)
                    .background(.regularMaterial, in: Circle())
                    .overlay(Circle().strokeBorder(.white.opacity(0.45)))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 5)
        .onChange(of: updated) {
            if !reduceMotion { withAnimation(.easeInOut(duration: 0.72)) { turn += 360 } }
        }
    }
}

private struct WeekView: View {
    let week: Week
    let today: Date
    let effectsEnabled: Bool

    var body: some View {
        let spans = Week.intervals(from: today, calendar: .current)
        let fresh = Calendar.current.isDate(week.started, inSameDayAs: today)
        if !fresh {
            Label("目前顯示上次儲存的預報。請執行捷徑，取得完整七天資料。", systemImage: "clock.badge.exclamationmark")
                .font(.subheadline).foregroundStyle(Color.mutedInk)
        }
        ForEach(spans, id: \.start) { span in
            let weather = week.days.first { Calendar.current.isDate($0.date, inSameDayAs: span.start) }
            let isToday = span.start == today
            let showCurrent = isToday && fresh
            VStack(spacing: 0) {
                ForecastCard(date: span.start, isToday: isToday, forecast: weather,
                             current: showCurrent ? week.temperature : nil,
                             condition: showCurrent ? week.condition : weather?.condition,
                             effectsEnabled: effectsEnabled)
                Divider().padding(.horizontal, 18)
                Agenda(span: span, events: week.events.filter { $0.overlaps(span) },
                       isToday: isToday, forecast: weather)
            }
            .journalCard()
        }
    }
}

extension View {
    func journalCard() -> some View {
        let shape = RoundedRectangle(cornerRadius: 25, style: .continuous)
        return background(Color(uiColor: .secondarySystemGroupedBackground))
            .clipShape(shape)
            .overlay(shape.strokeBorder(.white.opacity(0.14)))
            .shadow(color: Color.ink.opacity(0.065), radius: 12, y: 5)
    }
}

extension Color {
    static let ink = Color(red: 0.09, green: 0.22, blue: 0.33)
    static let sky = Color(red: 0.73, green: 0.88, blue: 0.98)
    static let paper = adaptive(0xF2F6FB, 0x0E151F)
    static let skyWash = adaptive(0xD5ECFF, 0x182F49)
    static let journalInk = adaptive(0x192F46, 0xF0F6FF)
    static let mutedInk = adaptive(0x526980, 0xB3C4D6)
    static let journalBlue = adaptive(0x1969B8, 0x7CC3FF)

    private static func adaptive(_ light: Int, _ dark: Int) -> Color {
        Color(uiColor: UIColor { traits in
            let rgb = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat(rgb >> 16) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
                           blue: CGFloat(rgb & 255) / 255, alpha: 1)
        })
    }
}
