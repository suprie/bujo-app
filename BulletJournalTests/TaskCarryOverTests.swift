import Foundation
import SwiftData
import Testing
@testable import BulletJournal

@MainActor
@Suite(.serialized)
struct TaskCarryOverTests {
    private struct StoreHarness {
        let container: ModelContainer
        let context: ModelContext
        let store: TaskStore
    }

    private func makeStore() throws -> StoreHarness {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(
            for: TaskItem.self, TaskReview.self, Reflection.self,
            configurations: config
        )
        let context = container.mainContext
        return StoreHarness(
            container: container,
            context: context,
            store: TaskStore(modelContext: context)
        )
    }

    private func insert(_ task: TaskItem, into context: ModelContext) throws {
        context.insert(task)
        try context.save()
    }

    @Test func taskDefaultsToActiveStatus() {
        let task = TaskItem(title: "Test Task")

        #expect(task.taskStatus == .active)
        #expect(task.status == TaskStatus.active.rawValue)
    }

    @Test func taskDefaultsToScheduledToday() {
        let task = TaskItem(title: "Today Task")

        #expect(task.scheduledDate.isToday)
    }

    @Test func taskCountsAgeInDays() {
        let threeDaysAgo = Calendar.current.date(byAdding: .day, value: -3, to: .now)!
        let task = TaskItem(title: "Old Task", createdAt: threeDaysAgo)

        #expect(task.ageInDays >= 3)
    }

    @Test func migrationStartsAtZero() {
        let task = TaskItem(title: "Test")

        #expect(task.migrationCount == 0)
    }

    @Test func needsReflectionAfterThreeMigrations() {
        let task = TaskItem(title: "Test", migrationCount: 3)

        #expect(task.needsReflection)
    }

    @Test func noReflectionNeededBeforeThreeMigrations() {
        let task = TaskItem(title: "Test", migrationCount: 2)

        #expect(!task.needsReflection)
    }

    @Test func completedAtIsNilWhenNotCompleted() {
        let task = TaskItem(title: "Test")

        #expect(task.completedAt == nil)
    }

    @Test func isCompletedFalseByDefault() {
        let task = TaskItem(title: "Test")

        #expect(!task.isCompleted)
    }

    @Test func isCompletedTrueWhenStatusCompleted() {
        let task = TaskItem(title: "Test")
        task.taskStatus = .completed
        task.completedAt = .now

        #expect(task.isCompleted)
        #expect(task.completedAt != nil)
    }

    @Test func statusCanChange() {
        let task = TaskItem(title: "Test")

        task.taskStatus = .archived
        task.archivedAt = .now

        #expect(task.taskStatus == .archived)
        #expect(task.archivedAt != nil)
    }

    @Test func noteStoresCorrectly() {
        let task = TaskItem(title: "Test", note: "A detailed note")

        #expect(task.note == "A detailed note")
    }

    @Test func migratedTaskHasIncrementedCount() {
        let task = TaskItem(title: "Carried Task", migrationCount: 2)
        task.migrationCount += 1

        #expect(task.migrationCount == 3)
        #expect(task.needsReflection)
    }

    @Test func dateStartOfDayIsMidnight() {
        let now = Date.now
        let start = now.startOfDay

        let components = Calendar.current.dateComponents([.hour, .minute, .second], from: start)
        #expect(components.hour == 0)
        #expect(components.minute == 0)
        #expect(components.second == 0)
    }

    @Test func createdAtIsSetOnInit() {
        let task = TaskItem(title: "Fresh Task")

        #expect(task.createdAt.isToday)
    }

    @Test func fetchCarriedOverTasksReturnsOnlyPastActiveTasks() async throws {
        let harness = try makeStore()
        let store = harness.store
        let context = harness.context
        let calendar = Calendar.current
        let threeDaysAgo = calendar.date(byAdding: .day, value: -3, to: .now)!
        let yesterday = calendar.date(byAdding: .day, value: -1, to: .now)!
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: .now)!

        let oldestActive = TaskItem(title: "Oldest active", createdAt: threeDaysAgo, scheduledDate: threeDaysAgo)
        let yesterdayActive = TaskItem(title: "Yesterday active", createdAt: yesterday, scheduledDate: yesterday)
        let completedPast = TaskItem(title: "Completed past", status: .completed, scheduledDate: yesterday)
        let archivedPast = TaskItem(title: "Archived past", status: .archived, scheduledDate: yesterday)
        let todayActive = TaskItem(title: "Today active")
        let futureActive = TaskItem(title: "Future active", scheduledDate: tomorrow)

        for task in [oldestActive, yesterdayActive, completedPast, archivedPast, todayActive, futureActive] {
            try insert(task, into: context)
        }

        let carried = try await store.fetchCarriedOverTasks()

        #expect(carried.map(\.title) == ["Oldest active", "Yesterday active"])
        #expect(carried.allSatisfy { $0.taskStatus == .active })
        #expect(carried.allSatisfy { $0.scheduledDate < Date.now.startOfDay })
    }

    @Test func hasCarryOverTasksReflectsPastActiveTasks() async throws {
        let harness = try makeStore()
        let store = harness.store
        let context = harness.context
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: .now)!
        let completedPast = TaskItem(title: "Completed past", status: .completed, scheduledDate: yesterday)

        try insert(completedPast, into: context)
        #expect(try await store.hasCarryOverTasks() == false)

        try insert(TaskItem(title: "Active past", scheduledDate: yesterday), into: context)
        #expect(try await store.hasCarryOverTasks())
    }

    @Test func carryOverToTodayReschedulesAndIncrementsMigrationCount() async throws {
        let harness = try makeStore()
        let store = harness.store
        let context = harness.context
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: .now)!
        let task = TaskItem(title: "Move forward", scheduledDate: yesterday, migrationCount: 2)
        try insert(task, into: context)

        try await store.carryOverToToday(task)

        #expect(task.scheduledDate.isToday)
        #expect(task.migrationCount == 3)
        #expect(task.needsReflection)
        #expect(try await store.hasCarryOverTasks() == false)
    }

    @Test func scheduleLaterReschedulesAndIncrementsMigrationCount() async throws {
        let harness = try makeStore()
        let store = harness.store
        let context = harness.context
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: .now)!
        let nextWeek = Calendar.current.date(byAdding: .day, value: 7, to: .now)!
        let task = TaskItem(title: "Schedule later", scheduledDate: yesterday, migrationCount: 1)
        try insert(task, into: context)

        try await store.scheduleLater(task, to: nextWeek)

        #expect(task.scheduledDate == nextWeek)
        #expect(task.migrationCount == 2)
        #expect(try await store.hasCarryOverTasks() == false)
    }
}
