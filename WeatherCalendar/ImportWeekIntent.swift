import AppIntents
import Foundation

struct ImportWeekIntent: AppIntent {
    static let title: LocalizedStringResource = "匯入七天天氣與行程"
    static let description = IntentDescription("將捷徑整理的七天預報和行事曆 JSON 儲存至晴日手帳。")

    @Parameter(title: "JSON 資料")
    var json: String

    static var parameterSummary: some ParameterSummary {
        Summary("將 \(\.$json) 匯入晴日手帳")
    }

    func perform() async throws -> some IntentResult {
        let week = try Week.parse(json)
        try await MainActor.run {
            guard case let .success(container) = WeekStore.shared else { throw ImportFailure.storage }
            try WeekStore.save(week, in: container)
        }
        return .result()
    }
}
