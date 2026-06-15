import Foundation
import SwiftData

@Model
final class Reflection {
    var id: UUID
    var taskId: UUID
    var reason: String
    var note: String
    var createdAt: Date

    init(taskId: UUID, reason: String, note: String = "") {
        self.id = UUID()
        self.taskId = taskId
        self.reason = reason
        self.note = note
        self.createdAt = .now
    }
}

enum PostponementReason: String, CaseIterable {
    case tooBig = "Too big"
    case notImportant = "Not important"
    case waitingForSomeone = "Waiting for someone"
    case noTime = "No time"
    case dontKnowWhereToStart = "Don't know where to start"
    case other = "Other"

    var label: String { rawValue }
}
