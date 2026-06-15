import SwiftData

@MainActor
enum TaskModelContainer {
    static let shared: ModelContainer = {
        do {
            return try ModelContainer(for: TaskItem.self, TaskReview.self, Reflection.self)
        } catch {
            fatalError("Failed to create model container: \(error)")
        }
    }()

    static func makeStore(dateProvider: DateProvider = SystemDateProvider()) -> TaskStore {
        TaskStore(modelContext: ModelContext(shared), dateProvider: dateProvider)
    }
}
