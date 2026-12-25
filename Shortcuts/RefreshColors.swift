// Run with swift on macOS. Only names and colors are requested from Calendar.
import AppKit
import CryptoKit

let script = """
const calendars = Application("Calendar").calendars
JSON.stringify(calendars().map(c => ({name: c.name(), color: c.color()})))
"""
let process = Process()
process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
process.arguments = ["-l", "JavaScript", "-e", script]
let output = Pipe()
process.standardOutput = output
try process.run()
let data = output.fileHandleForReading.readDataToEndOfFile()
process.waitUntilExit()
guard process.terminationStatus == 0 else { exit(1) }

struct Source: Decodable {
    let name: String
    let color: [CGFloat]?
}
var palette = [String: String]()
var duplicates = 0
for source in try JSONDecoder().decode([Source].self, from: data) {
    let name = source.name.trimmingCharacters(in: .whitespacesAndNewlines).precomposedStringWithCanonicalMapping
    guard !name.isEmpty, let rgb = source.color, rgb.count == 3,
          let color = NSColor(calibratedRed: rgb[0], green: rgb[1], blue: rgb[2], alpha: 1).usingColorSpace(.sRGB) else { continue }
    let key = Data(SHA256.hash(data: Data(name.utf8))).base64EncodedString()
    guard palette[key] == nil else { duplicates += 1; continue }
    palette[key] = [color.redComponent, color.greenComponent, color.blueComponent]
        .map { String(format: "%02X", Int(($0 * 255).rounded())) }.joined()
}
guard !palette.isEmpty else { print("沒有取得配色，保留原檔。"); exit(1) }
let target = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    .appendingPathComponent("WeatherCalendar/CalendarColors.json")
try JSONSerialization.data(withJSONObject: palette, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
    .write(to: target, options: .atomic)
print("已匯出 \(palette.count) 組配色，同名採用第一筆（略過 \(duplicates) 筆）。")
