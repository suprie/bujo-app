import Foundation
import SwiftData
import os

// MARK: - Status string constants (referenced by #Predicate macros)

private let statusActive = TaskStatus.active.rawValue
private let statusArchived = TaskStatus.archived.rawValue

@MainActor
final class TaskStore: TaskStoring, TaskCarryOverProviding {

    func toggleComplete(_ task: TaskItem) throws {
        if task.taskStatus == .completed {
            task.taskStatus = .active
            task.completedAt = nil
        } else {
            task.taskStatus = .completed
            task.completedAt = dateProvider.now
        }
        try modelContext.save()
    }

    func deleteTask(_ task: TaskItem) throws {
        modelContext.delete(task)
        try modelContext.save()
    }

    func updateTask(_ task: TaskItem, title: String, note: String) throws {
        task.title = title
        task.note = note
        try modelContext.save()
    }

    private let modelContext: ModelContext
    private let dateProvider: DateProvider
    private let logger = Logger(subsystem: "com.bulletjournal.app", category: "TaskStore")

    init(modelContext: ModelContext, dateProvider: DateProvider = SystemDateProvider()) {
        self.modelContext = modelContext
        self.dateProvider = dateProvider
    }

    // MARK: - Fetching

    func fetch(identifiers: [UUID]) async throws -> [TaskItem] {
        let predicate = #Predicate<TaskItem> { task in
            identifiers.contains(task.id)
        }
        let descriptor = FetchDescriptor<TaskItem>(predicate: predicate)
        return try modelContext.fetch(descriptor)
    }

    func fetchAllTasks() async throws -> [TaskItem] {
        let descriptor = FetchDescriptor<TaskItem>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        return try modelContext.fetch(descriptor)
    }

    func fetch(by uuid: UUID) async throws -> TaskItem? {
        let predicate = #Predicate<TaskItem> { task in
            task.id == uuid
        }
        var descriptor = FetchDescriptor<TaskItem>(predicate: predicate)
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }

    func add(task: TaskItem) async throws {
        modelContext.insert(task)
        try modelContext.save()
    }

    func fetchTasks(for date: Date) async throws -> [TaskItem] {
        let startOfDay = dateProvider.calendar.startOfDay(for: date)
        let nextDay = dateProvider.calendar.date(byAdding: .day, value: 1, to: startOfDay) ?? date
        let predicate = #Predicate<TaskItem> { task in
            task.scheduledDate >= startOfDay
            && task.scheduledDate < nextDay
        }
        let descriptor = FetchDescriptor<TaskItem>(
            predicate: predicate,
            sortBy: [SortDescriptor(\.createdAt)]
        )
        do {
            return try modelContext.fetch(descriptor)
        } catch {
            logger.error("Failed to fetch tasks for date: \(error.localizedDescription)")
            return []
        }
    }

    // MARK: - Carry Over

    func fetchCarriedOverTasks() async throws -> [TaskItem] {
        let todayStart = dateProvider.calendar.startOfDay(for: dateProvider.now)
        let predicate = #Predicate<TaskItem> { task in
            task.scheduledDate < todayStart
            && task.status == statusActive
        }
        let descriptor = FetchDescriptor<TaskItem>(
            predicate: predicate,
            sortBy: [SortDescriptor(\.scheduledDate), SortDescriptor(\.createdAt)]
        )
        do {
            return try modelContext.fetch(descriptor)
        } catch {
            logger.error("Failed to fetch carried-over tasks: \(error.localizedDescription)")
            return []
        }
    }

    func hasCarryOverTasks() async throws -> Bool {
        let todayStart = dateProvider.calendar.startOfDay(for: dateProvider.now)
        let predicate = #Predicate<TaskItem> { task in
            task.scheduledDate < todayStart
            && task.status == statusActive
        }
        var descriptor = FetchDescriptor<TaskItem>(predicate: predicate)
        descriptor.fetchLimit = 1
        return (try? modelContext.fetchCount(descriptor)) ?? 0 > 0
    }

    func carryOverToToday(_ task: TaskItem) async throws {
        task.migrationCount += 1
        task.scheduledDate = dateProvider.now
        try modelContext.save()
    }

    func scheduleLater(_ task: TaskItem, to date: Date) async throws {
        task.migrationCount += 1
        task.scheduledDate = date
        try modelContext.save()
    }

    // MARK: - Archive

    func archiveTask(_ task: TaskItem) async throws {
        task.taskStatus = .archived
        task.archivedAt = dateProvider.now
        try modelContext.save()
    }

    func restoreTask(_ task: TaskItem) async throws {
        task.taskStatus = .active
        task.archivedAt = nil
        task.scheduledDate = dateProvider.now
        try modelContext.save()
    }

    func fetchArchivedTasks() async throws -> [TaskItem] {
        let predicate = #Predicate<TaskItem> { task in
            task.status == statusArchived
        }
        let descriptor = FetchDescriptor<TaskItem>(
            predicate: predicate,
            sortBy: [SortDescriptor(\.archivedAt, order: .reverse)]
        )
        do {
            return try modelContext.fetch(descriptor)
        } catch {
            logger.error("Failed to fetch archived tasks: \(error.localizedDescription)")
            return []
        }
    }

    // MARK: - Reflection

    func saveReflection(taskId: UUID, reason: String, note: String) async throws {
        let reflection = Reflection(taskId: taskId, reason: reason, note: note)
        modelContext.insert(reflection)
        try modelContext.save()
    }

    // MARK: - Stats

    func tasksCompletedThisWeek(_ referenceDate: Date) -> Int {
        let weekAgo = dateProvider.calendar.date(byAdding: .day, value: -7, to: referenceDate) ?? referenceDate
        let predicate = #Predicate<TaskItem> { task in
            task.completedAt != nil
        }
        guard let tasks = try? modelContext.fetch(FetchDescriptor(predicate: predicate)) else { return 0 }
        return tasks.filter { ($0.completedAt ?? .distantPast) >= weekAgo }.count
    }

    func tasksArchivedThisWeek(_ referenceDate: Date) -> Int {
        let weekAgo = dateProvider.calendar.date(byAdding: .day, value: -7, to: referenceDate) ?? referenceDate
        let predicate = #Predicate<TaskItem> { task in
            task.archivedAt != nil
        }
        guard let tasks = try? modelContext.fetch(FetchDescriptor(predicate: predicate)) else { return 0 }
        return tasks.filter { ($0.archivedAt ?? .distantPast) >= weekAgo }.count
    }

    func averageTaskAge(_ referenceDate: Date) -> Double {
        let predicate = #Predicate<TaskItem> { task in
            task.status == statusActive
        }
        guard let tasks = try? modelContext.fetch(FetchDescriptor(predicate: predicate)),
              !tasks.isEmpty else { return 0 }
        let totalDays = tasks.reduce(0.0) { acc, task in
            acc + Double(dateProvider.calendar.dateComponents([.day], from: task.createdAt, to: referenceDate).day ?? 0)
        }
        return totalDays / Double(tasks.count)
    }

    func mostCommonPostponementReason() -> String? {
        let descriptor = FetchDescriptor<Reflection>(sortBy: [SortDescriptor(\.createdAt)])
        guard let reflections = try? modelContext.fetch(descriptor),
              !reflections.isEmpty else { return nil }
        let counts = Dictionary(grouping: reflections, by: { $0.reason })
            .mapValues(\.count)
        return counts.max(by: { $0.value < $1.value })?.key
    }
}
