import Foundation

@MainActor
protocol TaskStoring: Sendable {
    func fetchAllTasks() async throws -> [TaskItem]
    func fetch(by uuid: UUID) async throws -> TaskItem?
    func fetch(identifiers: [UUID]) async throws -> [TaskItem]
    func add(task: TaskItem) async throws
    func fetchTasks(for date: Date) async throws -> [TaskItem]
    func toggleComplete(_ task: TaskItem) throws
    func deleteTask(_ task: TaskItem) throws
    func updateTask(_ task: TaskItem, title: String, note: String) throws

    // Stats — implemented by the same store so the VM stays protocol-coupled.
    func tasksCompletedThisWeek(_ referenceDate: Date) -> Int
    func tasksArchivedThisWeek(_ referenceDate: Date) -> Int
    func averageTaskAge(_ referenceDate: Date) -> Double
    func mostCommonPostponementReason() -> String?
}
