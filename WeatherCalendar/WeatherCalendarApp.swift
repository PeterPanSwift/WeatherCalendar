import SwiftUI
import SwiftData

@main
struct WeatherCalendarApp: App {
    var body: some Scene {
        WindowGroup {
            switch WeekStore.shared {
            case .success(let container):
                ContentView()
                    .modelContainer(container)
            case .failure:
                ContentUnavailableView("無法讀取手帳", systemImage: "externaldrive.badge.exclamationmark",
                                       description: Text("請確認裝置有足夠空間，再重新開啟 App。"))
            }
        }
    }
}
