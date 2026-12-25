import SwiftUI
import SwiftData

struct WelcomeView: View {
    @Binding var showGuide: Bool
    @Binding var preview: Bool

    var body: some View {
        VStack(spacing: 0) {
            Image(.meadow).resizable().scaledToFit()
                .overlay { if !showGuide { SkyEffects(symbol: "sun.max.fill") } }
                .overlay(alignment: .leading) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("你好！").font(.largeTitle.bold())
                        Text("一起看看這一週").font(.headline)
                    }
                    .foregroundStyle(Color.ink)
                    .dynamicTypeSize(...DynamicTypeSize.xLarge)
                    .padding(.leading, 21)
                }
            VStack(alignment: .leading, spacing: 18) {
                Text("連接 iPhone 捷徑").font(.title2.bold())
                Text("用「更新晴日手帳」取得目前位置的天氣和七天行程。設定自動化後，每次打開手帳就能更新。")
                    .foregroundStyle(Color.mutedInk).lineSpacing(4)
                Button { showGuide = true } label: {
                    Label("查看設定步驟", systemImage: "square.stack.3d.up.fill")
                        .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent).buttonBorderShape(.capsule)
                .tint(Color(red: 0.09, green: 0.39, blue: 0.73))
                .foregroundStyle(.white)
                Button("先看七天範例") { preview = true }
                    .foregroundStyle(Color.journalBlue)
                    .frame(maxWidth: .infinity)
            }.padding(22)
        }
        .journalCard()
    }
}

struct GuideView: View {
    @Query private var snapshots: [SavedWeek]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if let saved = snapshots.first, let week = saved.week {
                    ImportSummary(week: week, updated: saved.updated)
                }
                Section("1  加入捷徑") {
                    Text("在 iPhone 點開專案隨附的「更新晴日手帳.shortcut」，選擇「加入捷徑」。")
                    Text("在「捷徑」手動執行一次，允許使用目前位置、天氣、行事曆，並允許將資料交給晴日手帳。")
                    if let url = URL(string: "shortcuts://run-shortcut?name=更新晴日手帳") {
                        Link("執行已加入的捷徑", destination: url)
                    }
                }
                Section("2  設定個人自動化") {
                    Text("在「捷徑」新增自動化操作，選「App」與「晴日手帳」。")
                    Text("選「已打開」並保持「已啟用」。若有「立即執行」選項，請選取它。")
                    Text("加入「執行捷徑」動作，指定「更新晴日手帳」並儲存。切回手帳確認最後更新時間。")
                }
                Section("本機資料") {
                    Text("更新時會先顯示上次的資料。若時間沒有改變，請到「捷徑」手動執行，檢查權限與網路。")
                    Text("溫度以攝氏顯示。跨日行程依每天涵蓋的時間分段顯示。")
                }
            }
            .navigationTitle("捷徑設定")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("完成") { dismiss() } }
            }
        }
    }
}

private struct ImportSummary: View {
    let week: Week
    let updated: Date

    var body: some View {
        let sources = Dictionary(grouping: week.events, by: \.calendarName)
        let names = sources.keys.filter { !$0.isEmpty }.sorted()
        Section("上次成功匯入 · 七天合計") {
            LabeledContent("更新時間", value: updated.formatted(.dateTime.month(.defaultDigits).day().hour().minute().second().locale(.taiwan)))
            if let count = week.receivedCount {
                LabeledContent("捷徑傳入", value: "\(count) 筆")
            }
            LabeledContent("保留行程", value: "\(week.events.count) 筆")
            if let unnamed = sources[""] {
                LabeledContent("未提供來源", value: "\(unnamed.count) 筆")
                Text("這次匯入缺少行事曆來源。請更新「更新晴日手帳」捷徑並重新執行。")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        if !names.isEmpty {
            Section {
                ForEach(names, id: \.self) { name in
                    CalendarTintPicker(name: name, count: sources[name]?.count ?? 0)
                }
            } header: {
                Text("行事曆顏色")
            } footer: {
                Text("預設使用從 Mac 匯入的配色。點選名稱可換色或恢復預設。同名行事曆共用顏色。")
            }
        }
    }
}

extension Week {
    static func example(_ today: Date) -> Week {
        let spans = intervals(from: today, calendar: .current)
        let values = [("晴時多雲", 26, 19, 10), ("午後陣雨", 24, 18, 70), ("多雲", 25, 19, 30),
                      ("晴朗", 27, 20, 0), ("晴時多雲", 26, 18, 10), ("小雨", 23, 17, 60), ("多雲", 24, 18, 20)]
        let days = zip(spans, values).map { span, value in
            Forecast(date: span.start, condition: value.0, high: value.1, low: value.2, rain: value.3)
        }
        func event(_ title: String, _ day: Int, _ hour: Int, _ minutes: Int, _ source: String) -> Appointment {
            let start = spans[day].start.addingTimeInterval(Double(hour * 3600))
            return Appointment(title: title, start: start, end: start.addingTimeInterval(Double(minutes * 60)), calendar: source)
        }
        return Week(started: today, condition: "晴時多雲", temperature: 23, days: days,
                    events: [event("團隊週會", 0, 9, 45, "工作"), event("和小晴吃午餐", 0, 12, 90, "生活"),
                             event("瑜珈課", 0, 18, 60, "運動"), event("圖書館還書", 1, 10, 30, "生活"),
                             event("河濱散步", 3, 16, 60, "運動"), event("家庭聚餐", 6, 18, 120, "生活")])
    }
}
