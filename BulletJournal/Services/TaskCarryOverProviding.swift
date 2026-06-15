import Foundation

@MainActor
protocol TaskCarryOverProviding {
    func fetchCarriedOverTasks() async throws -> [TaskItem]
    func carryOverToToday(_ task: TaskItem) async throws
    func scheduleLater(_ task: TaskItem, to date: Date) async throws
    func archiveTask(_ task: TaskItem) async throws
    func restoreTask(_ task: TaskItem) async throws
    func fetchArchivedTasks() async throws -> [TaskItem]
    func saveReflection(taskId: UUID, reason: String, note: String) async throws
    func hasCarryOverTasks() async throws -> Bool
}
