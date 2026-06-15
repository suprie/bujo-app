import Foundation
import SwiftData

enum ReviewAction: String, Codable {
    case keepForToday
    case scheduleLater
    case archive
    case delete
}

@Model
final class TaskReview {
    var id: UUID
    var taskId: UUID
    var reviewedAt: Date
    var action: String

    var reviewAction: ReviewAction {
        get { ReviewAction(rawValue: action) ?? .keepForToday }
        set { action = newValue.rawValue }
    }

    init(taskId: UUID, action: ReviewAction) {
        self.id = UUID()
        self.taskId = taskId
        self.reviewedAt = .now
        self.action = action.rawValue
    }
}
