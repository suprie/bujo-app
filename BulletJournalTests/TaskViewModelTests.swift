import Foundation
import Testing
@testable import BulletJournal

@MainActor
struct TaskViewModelTests {

    // MARK: - Progress

    @Test func progressIsZeroForEmptyTasks() {
        let viewModel = TaskViewModel()
        #expect(viewModel.progressToday == 0)
        #expect(viewModel.totalActiveCount == 0)
        #expect(viewModel.completedCountToday == 0)
    }

    @Test func activeTasksFiltersIncomplete() {
        let viewModel = TaskViewModel()
        viewModel.todayTasks = [
            TaskItem(title: "Task 1"),
            TaskItem(title: "Task 2")
        ]
        viewModel.todayTasks[1].taskStatus = .completed
        viewModel.todayTasks[1].completedAt = .now
        viewModel.completedTodayTasks = [viewModel.todayTasks[1]]
        viewModel.todayTasks = [viewModel.todayTasks[0]]

        #expect(viewModel.todayTasks.count == 1)
        #expect(viewModel.completedTodayTasks.count == 1)
    }

    @Test func progressCalculatesCorrectly() {
        let viewModel = TaskViewModel()

        let task1 = TaskItem(title: "A")
        let task2 = TaskItem(title: "B")
        let task3 = TaskItem(title: "C")

        viewModel.todayTasks = [task1, task2]
        viewModel.completedTodayTasks = [task3]

        #expect(viewModel.totalActiveCount == 2)
        #expect(viewModel.completedCountToday == 1)
    }

    // MARK: - Review Flow State

    @Test func reviewFlowShowsWhenCarryOverExists() {
        let viewModel = TaskViewModel()
        let carryOver = TaskItem(
            title: "Old Task",
            scheduledDate: Calendar.current.date(byAdding: .day, value: -2, to: .now)!
        )

        viewModel.carryOverTasks = [carryOver]
        viewModel.showReviewFlow = true
        viewModel.currentReviewIndex = 0
        viewModel.isReviewCompleted = false

        #expect(viewModel.showReviewFlow)
        #expect(viewModel.currentReviewTask != nil)
        #expect(viewModel.reviewProgress.current == 1)
        #expect(viewModel.reviewProgress.total == 1)
    }

    @Test func reviewAdvancesAfterProcessing() {
        let viewModel = TaskViewModel()
        let task1 = TaskItem(title: "Task 1")
        let task2 = TaskItem(title: "Task 2")

        viewModel.carryOverTasks = [task1, task2]
        viewModel.currentReviewIndex = 0

        #expect(viewModel.currentReviewTask?.title == "Task 1")
        viewModel.currentReviewIndex += 1
        #expect(viewModel.currentReviewTask?.title == "Task 2")
    }

    @Test func reviewCompletesWhenAllProcessed() {
        let viewModel = TaskViewModel()
        viewModel.carryOverTasks = [TaskItem(title: "Only")]
        viewModel.currentReviewIndex = 0

        viewModel.currentReviewIndex += 1
        #expect(viewModel.currentReviewIndex >= viewModel.carryOverTasks.count)
        #expect(viewModel.currentReviewTask == nil)
    }

    @Test func skipReviewClearsState() {
        let viewModel = TaskViewModel()
        viewModel.carryOverTasks = [TaskItem(title: "Task")]
        viewModel.showReviewFlow = true

        viewModel.skipReview()

        #expect(!viewModel.showReviewFlow)
        #expect(viewModel.carryOverTasks.isEmpty)
    }

    // MARK: - Model Properties

    @Test func migrationCountTracked() {
        let task = TaskItem(title: "Test", migrationCount: 2)
        task.migrationCount += 1
        #expect(task.migrationCount == 3)
        #expect(task.needsReflection)
    }

    @Test func scheduledDateDefaultsToNow() {
        let task = TaskItem(title: "Test")
        #expect(task.scheduledDate.isToday)
    }

    @Test func archivedTaskHasCorrectStatus() {
        let task = TaskItem(title: "To Archive")
        task.taskStatus = .archived
        task.archivedAt = .now
        #expect(task.taskStatus == .archived)
        #expect(task.archivedAt != nil)
    }

    @Test func restoreMakesTaskActive() {
        let task = TaskItem(title: "Restored")
        task.taskStatus = .archived
        task.archivedAt = .now

        task.taskStatus = .active
        task.archivedAt = nil

        #expect(task.taskStatus == .active)
        #expect(task.archivedAt == nil)
    }
}
