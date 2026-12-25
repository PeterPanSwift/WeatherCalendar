import SwiftUI
import CryptoKit

extension Appointment {
    var calendarName: String {
        calendar?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }
}

// Shortcuts supplies a calendar name, but no system calendar color.
enum CalendarTint: String, CaseIterable {
    case calendar = "行事曆配色"
    case red = "紅色", orange = "橘色", yellow = "黃色", green = "綠色"
    case teal = "青色", blue = "藍色", purple = "紫色", pink = "粉紅色"

    private static let palette: [String: String] = {
        guard let url = Bundle.main.url(forResource: "CalendarColors", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let values = try? JSONDecoder().decode([String: String].self, from: data) else { return [:] }
        return values
    }()

    static func hex(for name: String) -> String? {
        let key = Data(SHA256.hash(data: Data(name.precomposedStringWithCanonicalMapping.utf8))).base64EncodedString()
        return palette[key]
    }

    func color(for name: String) -> Color {
        switch self {
        case .calendar:
            guard let hex = Self.hex(for: name), hex.count == 6, let rgb = UInt32(hex, radix: 16) else {
                return name == "運動" ? .orange : .teal
            }
            return Color(.sRGB, red: Double(rgb >> 16) / 255,
                         green: Double((rgb >> 8) & 255) / 255, blue: Double(rgb & 255) / 255)
        case .red: return .red
        case .orange: return .orange
        case .yellow: return .yellow
        case .green: return .green
        case .teal: return .teal
        case .blue: return .blue
        case .purple: return .purple
        case .pink: return .pink
        }
    }

    static func preference(for name: String) -> AppStorage<Self> {
        AppStorage(wrappedValue: .calendar, "calendarTint.\(name)")
    }
}

struct CalendarTintPicker: View {
    let name: String
    let count: Int
    @AppStorage private var tint: CalendarTint

    init(name: String, count: Int) {
        self.name = name
        self.count = count
        _tint = CalendarTint.preference(for: name)
    }

    private func label(for option: CalendarTint) -> String {
        guard option == .calendar else { return option.rawValue }
        guard let hex = CalendarTint.hex(for: name) else { return "手帳預設色" }
        return "行事曆配色 #\(hex)"
    }

    var body: some View {
        Menu {
            Picker("行事曆顏色", selection: $tint) {
                ForEach(CalendarTint.allCases, id: \.self) { option in
                    Text(label(for: option)).tag(option)
                }
            }
        } label: {
            HStack {
                Circle().fill(tint.color(for: name)).frame(width: 12, height: 12)
                Text(name).foregroundStyle(.primary)
                Spacer()
                Text("\(count) 筆").foregroundStyle(.secondary)
                Image(systemName: "chevron.up.chevron.down").font(.caption)
            }
            .font(.subheadline)
            .contentShape(Rectangle())
        }
        .accessibilityLabel("\(name)，\(count) 筆，行事曆顏色")
        .accessibilityValue(label(for: tint))
    }
}
