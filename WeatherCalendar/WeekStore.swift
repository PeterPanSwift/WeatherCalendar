import Foundation
import SwiftData

// The shortcut always supplies a complete replacement, including an empty
// calendar. Keep a single versioned snapshot so the UI can't mix two runs.
@Model
final class SavedWeek {
    @Attribute(.unique) var key: String
    var updated: Date
    var started: Date
    var content: Data

    var week: Week? { try? JSONDecoder().decode(Week.self, from: content) }

    init(started: Date, updated: Date, content: Data) {
        key = "week"
        self.started = started
        self.updated = updated
        self.content = content
    }
}

@MainActor
enum WeekStore {
    static let shared = Result { try ModelContainer(for: SavedWeek.self) }

    static func save(_ week: Week, in container: ModelContainer, now: Date = .now) throws {
        let context = container.mainContext
        let content = try JSONEncoder().encode(week)
        do {
            if let saved = try context.fetch(FetchDescriptor<SavedWeek>()).first {
                // An earlier shortcut may finish later than a more recent run.
                guard saved.started < week.started else { return }
                saved.content = content
                saved.started = week.started
                saved.updated = now
            } else {
                context.insert(SavedWeek(started: week.started, updated: now, content: content))
            }
            try context.save()
        } catch {
            context.rollback()
            throw ImportFailure.storage
        }
    }
}
