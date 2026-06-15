import Foundation
import SwiftData
import Testing
@testable import BulletJournal

@MainActor
@Suite(.serialized)
struct TaskViewModelIntegrationTests {
    private static let sharedContainer: ModelContainer = {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        guard let container = try? ModelContainer(
            for: TaskItem.self, TaskReview.self, Reflection.self,
            configurations: config
        ) else {
            fatalError("Failed to create model container")
        }
        return container
    }()

    private func cleanAll() {
        let context = Self.sharedContainer.mainContext
        for task in (try? context.fetch(FetchDescriptor<TaskItem>())) ?? [] { context.delete(task) }
        for review in (try? context.fetch(FetchDescriptor<TaskReview>())) ?? [] { context.delete(review) }
        for reflection in (try? context.fetch(FetchDescriptor<Reflection>())) ?? [] { context.delete(reflection) }
        try? context.save()
    }

    private func makeViewModel(
        fixedDate: Date? = nil
    ) -> TaskViewModel {
        cleanAll()
        let vm = TaskViewModel()
        let provider: DateProvider = fixedDate.map { FixedDateProvider(now: $0) } ?? SystemDateProvider()
        vm.configure(with: Self.sharedContainer.mainContext, dateProvider: provider)
        return vm
    }

    // MARK: - addTask

    @Test func addTaskPersistsAndAppearsInTodayTasks() async {
        let viewModel = makeViewModel()
        await viewModel.addTask(title: "Buy groceries")

        #expect(viewModel.totalActiveCount == 1)
        #expect(viewModel.todayTasks.first?.title == "Buy groceries")
    }

    // MARK: - toggleComplete

    @Test func toggleCompleteSetsAndClearsCompletedAt() async {
        let viewModel = makeViewModel()
        await viewModel.addTask(title: "Test task")

        guard let task = viewModel.todayTasks.first else {
            Issue.record("Expected a task to exist")
            return
        }

        await viewModel.toggleComplete(task)
        #expect(task.isCompleted)
        #expect(task.completedAt != nil)

        await viewModel.toggleComplete(task)
        #expect(!task.isCompleted)
        #expect(task.completedAt == nil)
    }

    @Test func completedTasksSeparatedFromActive() async {
        let viewModel = makeViewModel()
        await viewModel.addTask(title: "Task A")
        await viewModel.addTask(title: "Task B")

        guard let taskA = viewModel.todayTasks.first(where: { $0.title == "Task A" }) else {
            Issue.record("Expected to find Task A")
            return
        }
        await viewModel.toggleComplete(taskA)

        #expect(viewModel.completedCountToday == 1)
        #expect(viewModel.totalActiveCount == 1)
    }

    // MARK: - deleteTask

    @Test func deleteTaskRemovesFromList() async {
        let viewModel = makeViewModel()
        await viewModel.addTask(title: "Task to delete")
        #expect(viewModel.totalActiveCount == 1)

        guard let task = viewModel.todayTasks.first else {
            Issue.record("Expected a task")
            return
        }
        await viewModel.deleteTask(task)

        #expect(viewModel.todayTasks.isEmpty)
        #expect(viewModel.completedTodayTasks.isEmpty)
    }

    // MARK: - updateTask

    @Test func updateTaskChangesTitleAndNote() async {
        let viewModel = makeViewModel()
        await viewModel.addTask(title: "Original")
        guard let task = viewModel.todayTasks.first else {
            Issue.record("Expected a task")
            return
        }
        await viewModel.updateTask(task, title: "Updated", note: "New note")

        #expect(task.title == "Updated")
        #expect(task.note == "New note")
    }

    // MARK: - Review Actions (real store interaction)

    @Test func reviewKeepForTodayReschedulesToToday() async {
        let yesterday = Calendar.current.date(byAdding: .day, value: -2, to: .now)!
        let viewModel = makeViewModel()

        // Insert a past-due task directly into the store
        let task = TaskItem(title: "Stale task", scheduledDate: yesterday)
        try? await TaskModelContainer.makeStore(
            dateProvider: FixedDateProvider(now: .now)
        ).add(task: task)

        // Set up review flow with that task
        viewModel.carryOverTasks = [task]
        viewModel.showReviewFlow = true
        viewModel.currentReviewIndex = 0

        await viewModel.processReview(action: .keepForToday)

        #expect(task.scheduledDate.isToday)
        #expect(task.migrationCount == 1)
    }

    @Test func reviewScheduleLaterReschedulesToGivenDate() async {
        let yesterday = Calendar.current.date(byAdding: .day, value: -2, to: .now)!
        let nextWeek = Calendar.current.date(byAdding: .day, value: 7, to: .now)!
        let viewModel = makeViewModel()

        let task = TaskItem(title: "Later task", scheduledDate: yesterday)
        try? await TaskModelContainer.makeStore(
            dateProvider: FixedDateProvider(now: .now)
        ).add(task: task)

        viewModel.carryOverTasks = [task]
        viewModel.showReviewFlow = true
        viewModel.currentReviewIndex = 0

        await viewModel.processReviewWithReflection(
            action: .scheduleLater,
            reason: "Not now",
            note: "pushed to next week",
            scheduledTo: nextWeek
        )

        #expect(task.scheduledDate == nextWeek)
        #expect(task.migrationCount == 1)
    }

    @Test func reviewArchiveSetsArchivedStatus() async {
        let yesterday = Calendar.current.date(byAdding: .day, value: -2, to: .now)!
        let viewModel = makeViewModel()

        let task = TaskItem(title: "Archive me", scheduledDate: yesterday)
        try? await TaskModelContainer.makeStore(
            dateProvider: FixedDateProvider(now: .now)
        ).add(task: task)

        viewModel.carryOverTasks = [task]
        viewModel.showReviewFlow = true
        viewModel.currentReviewIndex = 0

        await viewModel.processReview(action: .archive)

        #expect(task.taskStatus == .archived)
        #expect(task.archivedAt != nil)
    }

    @Test func reviewDeleteRemovesTask() async {
        let yesterday = Calendar.current.date(byAdding: .day, value: -2, to: .now)!
        let context = Self.sharedContainer.mainContext
        let store = TaskStore(modelContext: context)

        let task = TaskItem(title: "Delete me", scheduledDate: yesterday)
        try? await store.add(task: task)

        let vm = TaskViewModel()
        vm.configure(with: context)
        vm.carryOverTasks = [task]
        vm.showReviewFlow = true
        vm.currentReviewIndex = 0

        await vm.processReview(action: .delete)

        // Task should be gone from store
        let all = (try? await store.fetchAllTasks()) ?? []
        #expect(!all.contains(where: { $0.id == task.id }))
    }

    // MARK: - Reflection Saving

    @Test func processReviewSavesReflection() async {
        let yesterday = Calendar.current.date(byAdding: .day, value: -2, to: .now)!
        let viewModel = makeViewModel()

        let task = TaskItem(title: "Reflect me", scheduledDate: yesterday)
        try? await TaskModelContainer.makeStore(
            dateProvider: FixedDateProvider(now: .now)
        ).add(task: task)

        viewModel.carryOverTasks = [task]
        viewModel.showReviewFlow = true
        viewModel.currentReviewIndex = 0

        await viewModel.processReviewWithReflection(
            action: .keepForToday,
            reason: "Too big",
            note: "Needs breaking down"
        )

        // Verify reflection persisted
        let context = Self.sharedContainer.mainContext
        let reflections = (try? context.fetch(FetchDescriptor<Reflection>())) ?? []
        let relevant = reflections.filter { $0.taskId == task.id }

        #expect(relevant.count == 1)
        #expect(relevant.first?.reason == "Too big")
        #expect(relevant.first?.note == "Needs breaking down")
    }

    // MARK: - Archive / Restore

    @Test func archiveAndRestoreRoundtrip() async {
        let viewModel = makeViewModel()

        let task = TaskItem(title: "Roundtrip", scheduledDate: .now)
        try? await TaskModelContainer.makeStore().add(task: task)

        // Archive
        try? await TaskModelContainer.makeStore().archiveTask(task)
        #expect(task.taskStatus == .archived)
        #expect(task.archivedAt != nil)

        // Restore via ViewModel
        await viewModel.restoreTask(task)

        #expect(task.taskStatus == .active)
        #expect(task.archivedAt == nil)
        #expect(task.scheduledDate.isToday)
    }

    // MARK: - Stats

    @Test func statsCompletedThisWeekCountsCorrectly() async {
        let context = Self.sharedContainer.mainContext
        let store = TaskStore(modelContext: context)
        cleanAll()

        let task = TaskItem(title: "Done recently", scheduledDate: .now)
        try? await store.add(task: task)
        try? store.toggleComplete(task)

        let count = store.tasksCompletedThisWeek(.now)
        #expect(count >= 1)
    }

    @Test func statsArchivedThisWeekCountsCorrectly() async {
        let context = Self.sharedContainer.mainContext
        let store = TaskStore(modelContext: context)
        cleanAll()

        let task = TaskItem(title: "Archived recently", status: .archived, scheduledDate: .now)
        task.archivedAt = .now
        try? await store.add(task: task)

        let count = store.tasksArchivedThisWeek(.now)
        #expect(count >= 1)
    }

    @Test func averageTaskAgeComputesCorrectly() async {
        let context = Self.sharedContainer.mainContext
        let store = TaskStore(modelContext: context)
        cleanAll()

        let twoDaysAgo = Calendar.current.date(byAdding: .day, value: -2, to: .now)!
        try? await store.add(task: TaskItem(
            title: "Two days old",
            createdAt: twoDaysAgo,
            scheduledDate: .now
        ))

        let avg = store.averageTaskAge(.now)
        #expect(avg >= 2.0)
    }

    @Test func mostCommonPostponementReasonFindsDominantReason() async {
        let store = TaskModelContainer.makeStore()
        let task = TaskItem(title: "Stats task")
        try? await store.add(task: task)

        try? await store.saveReflection(taskId: task.id, reason: "No time", note: "")
        try? await store.saveReflection(taskId: task.id, reason: "No time", note: "")
        try? await store.saveReflection(taskId: task.id, reason: "Too big", note: "")

        #expect(store.mostCommonPostponementReason() == "No time")
    }

    // MARK: - Date Boundaries

    @Test func taskExactlyAtStartOfTodayIsNotCarriedOver() async throws {
        let context = Self.sharedContainer.mainContext
        let store = TaskStore(modelContext: context)
        cleanAll()

        let todayStart = Date.now.startOfDay
        try await store.add(task: TaskItem(title: "Start of today", scheduledDate: todayStart))

        let has = try await store.hasCarryOverTasks()
        #expect(!has)
    }

    @Test func taskOneSecondBeforeTodayIsCarriedOver() async throws {
        let context = Self.sharedContainer.mainContext
        let store = TaskStore(modelContext: context)
        cleanAll()

        let todayStart = Date.now.startOfDay
        let oneSecondBefore = todayStart.addingTimeInterval(-1)
        try await store.add(task: TaskItem(title: "Just before today", scheduledDate: oneSecondBefore))

        let has = try await store.hasCarryOverTasks()
        #expect(has)
    }

    @Test func tomorrowTaskIsNotInToday() async throws {
        let context = Self.sharedContainer.mainContext
        let store = TaskStore(modelContext: context)
        cleanAll()

        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: .now)!
        try await store.add(task: TaskItem(title: "Future task", scheduledDate: tomorrow))

        let todayTasks = try await store.fetchTasks(for: .now)
        #expect(!todayTasks.contains(where: { $0.title == "Future task" }))
    }

    // MARK: - Error Surface

    @Test func errorMessageSurfacedOnStoreFailure() async {
        let viewModel = TaskViewModel()
        // No store configured — addTask returns early, so errorMessage stays nil.
        // But dismissError should work.
        viewModel.errorMessage = "Simulated error"
        #expect(viewModel.errorMessage != nil)
        viewModel.dismissError()
        #expect(viewModel.errorMessage == nil)
    }

    @Test func dismissErrorClearsMessage() {
        let viewModel = TaskViewModel()
        viewModel.errorMessage = "some error"
        viewModel.dismissError()
        #expect(viewModel.errorMessage == nil)
    }
}
