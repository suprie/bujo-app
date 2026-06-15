import Foundation
import SwiftData

enum TaskStatus: String, Codable {
    case active
    case completed
    case archived
}

@Model
final class TaskItem {
    var id: UUID
    var title: String
    var note: String
    var status: String
    var createdAt: Date
    var completedAt: Date?
    var archivedAt: Date?
    var migrationCount: Int
    var scheduledDate: Date

    var taskStatus: TaskStatus {
        get { TaskStatus(rawValue: status) ?? .active }
        set { status = newValue.rawValue }
    }

    var ageInDays: Int {
        Calendar.current.dateComponents([.day], from: createdAt, to: .now).day ?? 0
    }

    var isCompleted: Bool {
        taskStatus == .completed
    }

    var needsReflection: Bool {
        migrationCount >= 3
    }

    init(
        title: String,
        note: String = "",
        createdAt: Date = .now,
        status: TaskStatus = .active,
        scheduledDate: Date = .now,
        migrationCount: Int = 0
    ) {
        self.id = UUID()
        self.title = title
        self.note = note
        self.status = status.rawValue
        self.createdAt = createdAt
        self.scheduledDate = scheduledDate
        self.migrationCount = migrationCount
        self.completedAt = nil
        self.archivedAt = nil
    }
}
