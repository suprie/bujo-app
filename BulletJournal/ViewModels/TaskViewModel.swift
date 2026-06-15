import Foundation
import SwiftData
import Observation
import os

@MainActor
@Observable
final class TaskViewModel {
    // MARK: - Data
    var todayTasks: [TaskItem] = []
    var completedTodayTasks: [TaskItem] = []
    var archivedTasks: [TaskItem] = []

    // MARK: - Review Flow
    var showReviewFlow = false
    var carryOverTasks: [TaskItem] = []
    var currentReviewIndex = 0
    var isReviewCompleted = false

    // MARK: - Stats
    var tasksCompletedThisWeek = 0
    var tasksArchivedThisWeek = 0
    var averageTaskAge: Double = 0
    var commonPostponementReason: String?

    // MARK: - Error surface
    var errorMessage: String?

    private var taskStore: (TaskStoring & TaskCarryOverProviding)?
    private var dateProvider: DateProvider = SystemDateProvider()
    private let logger = Logger(subsystem: "com.bulletjournal.app", category: "TaskViewModel")

    // MARK: - Configuration

    func configure(with context: ModelContext, dateProvider: DateProvider = SystemDateProvider()) {
        let store = TaskStore(modelContext: context, dateProvider: dateProvider)
        self.taskStore = store
        self.dateProvider = dateProvider
        Task { @MainActor in await refreshAll() }
    }

    // MARK: - Refresh

    func refreshAll() async {
        guard taskStore != nil else { return }
        await refreshToday()
        await checkCarryOver()
        await refreshStats()
    }

    private func refreshToday() async {
        guard let taskStore else { return }
        do {
            let fetched = try await taskStore.fetchTasks(for: dateProvider.now)
            todayTasks = fetched.filter { $0.taskStatus == .active }
            completedTodayTasks = fetched.filter { $0.taskStatus == .completed }
        } catch {
            logError("refreshToday", error)
        }
    }

    private func checkCarryOver() async {
        guard let taskStore else { return }
        do {
            let has = try await taskStore.hasCarryOverTasks()
            if has {
                let carried = try await taskStore.fetchCarriedOverTasks()
                carryOverTasks = carried
                if !carried.isEmpty && !showReviewFlow {
                    showReviewFlow = true
                    currentReviewIndex = 0
                    isReviewCompleted = false
                }
            }
        } catch {
            logError("checkCarryOver", error)
        }
    }

    private func refreshStats() async {
        guard let taskStore else { return }
        let now = dateProvider.now
        tasksCompletedThisWeek = taskStore.tasksCompletedThisWeek(now)
        tasksArchivedThisWeek = taskStore.tasksArchivedThisWeek(now)
        averageTaskAge = taskStore.averageTaskAge(now)
        commonPostponementReason = taskStore.mostCommonPostponementReason()
    }

    // MARK: - Today Actions

    func addTask(title: String) async {
        let trimmed = title.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, let taskStore else { return }
        let task = TaskItem(title: trimmed, scheduledDate: dateProvider.now)
        do {
            try await taskStore.add(task: task)
            await refreshToday()
        } catch {
            logError("addTask", error)
            errorMessage = "Could not add task."
        }
    }

    func toggleComplete(_ task: TaskItem) async {
        guard let taskStore else { return }
        do {
            try taskStore.toggleComplete(task)
        } catch {
            logError("toggleComplete", error)
            errorMessage = "Could not update task."
        }
        await refreshToday()
    }

    func deleteTask(_ task: TaskItem) async {
        guard let taskStore else { return }
        do {
            try taskStore.deleteTask(task)
        } catch {
            logError("deleteTask", error)
            errorMessage = "Could not delete task."
        }
        await refreshAll()
    }

    func updateTask(_ task: TaskItem, title: String, note: String) async {
        guard let taskStore else { return }
        do {
            try taskStore.updateTask(task, title: title, note: note)
        } catch {
            logError("updateTask", error)
            errorMessage = "Could not update task."
        }
        await refreshToday()
    }

    // MARK: - Review Flow

    var currentReviewTask: TaskItem? {
        guard currentReviewIndex < carryOverTasks.count else { return nil }
        return carryOverTasks[currentReviewIndex]
    }

    var reviewProgress: (current: Int, total: Int) {
        (currentReviewIndex + 1, carryOverTasks.count)
    }

    func processReview(action: ReviewAction) async {
        guard let taskStore, let task = currentReviewTask else { return }

        do {
            try await taskStore.saveReflection(taskId: task.id, reason: "reviewed", note: action.rawValue)
        } catch {
            logError("saveReflection", error)
        }

        do {
            switch action {
            case .keepForToday:
                try await taskStore.carryOverToToday(task)
            case .scheduleLater:
                let tomorrow = dateProvider.calendar.date(byAdding: .day, value: 1, to: dateProvider.now) ?? dateProvider.now
                try await taskStore.scheduleLater(task, to: tomorrow)
            case .archive:
                try await taskStore.archiveTask(task)
            case .delete:
                try taskStore.deleteTask(task)
            }
        } catch {
            logError("processReview:\(action)", error)
            errorMessage = "Could not process review."
            return
        }

        advanceReview()
    }

    func processReviewWithReflection(
        action: ReviewAction, reason: String, note: String, scheduledTo: Date? = nil
    ) async {
        guard let taskStore, let task = currentReviewTask else { return }

        do {
            try await taskStore.saveReflection(taskId: task.id, reason: reason, note: note)
        } catch {
            logError("saveReflection", error)
        }

        do {
            switch action {
            case .keepForToday:
                try await taskStore.carryOverToToday(task)
            case .scheduleLater:
                let date = scheduledTo ?? dateProvider.calendar.date(
                    byAdding: .day, value: 1, to: dateProvider.now
                ) ?? dateProvider.now
                try await taskStore.scheduleLater(task, to: date)
            case .archive:
                try await taskStore.archiveTask(task)
            case .delete:
                try taskStore.deleteTask(task)
            }
        } catch {
            logError("processReviewWithReflection:\(action)", error)
            errorMessage = "Could not process review."
            return
        }

        advanceReview()
    }

    private func advanceReview() {
        currentReviewIndex += 1
        if currentReviewIndex >= carryOverTasks.count {
            isReviewCompleted = true
            showReviewFlow = false
            carryOverTasks = []
            Task { @MainActor in await refreshAll() }
        }
    }

    func skipReview() {
        showReviewFlow = false
        carryOverTasks = []
        Task { @MainActor in await refreshAll() }
    }

    // MARK: - Archive

    func refreshArchived() async {
        guard let taskStore else { return }
        do {
            archivedTasks = try await taskStore.fetchArchivedTasks()
        } catch {
            logError("refreshArchived", error)
        }
    }

    func restoreTask(_ task: TaskItem) async {
        guard let taskStore else { return }
        do {
            try await taskStore.restoreTask(task)
            await refreshArchived()
        } catch {
            logError("restoreTask", error)
            errorMessage = "Could not restore task."
        }
    }

    // MARK: - Progress

    var totalActiveCount: Int { todayTasks.count }
    var completedCountToday: Int { completedTodayTasks.count }
    var progressToday: Double {
        let total = totalActiveCount + completedCountToday
        guard total > 0 else { return 0 }
        return Double(completedCountToday) / Double(total)
    }

    func dismissError() {
        errorMessage = nil
    }

    // MARK: - Sync wrappers for SwiftUI (avoids Task-name-clash in View contexts)

    func addTaskSync(title: String) { Task { await addTask(title: title) } }
    func toggleCompleteSync(_ task: TaskItem) { Task { await toggleComplete(task) } }
    func deleteTaskSync(_ task: TaskItem) { Task { await deleteTask(task) } }
    func updateTaskSync(_ task: TaskItem, title: String, note: String) {
        Task { await updateTask(task, title: title, note: note) }
    }
    func restoreTaskSync(_ task: TaskItem) { Task { await restoreTask(task) } }
    func processReviewSync(action: ReviewAction) { Task { await processReview(action: action) } }
    func processReviewWithReflectionSync(
        action: ReviewAction, reason: String, note: String, scheduledTo: Date? = nil
    ) {
        Task { await processReviewWithReflection(
            action: action, reason: reason, note: note, scheduledTo: scheduledTo
        )}
    }
    func refreshArchivedSync() { Task { await refreshArchived() } }

    // MARK: - Logging

    private func logError(_ context: String, _ error: Error) {
        logger.error("[\(context)] \(error.localizedDescription)")
    }
}
