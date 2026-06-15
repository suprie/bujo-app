//import AppIntents
//import CoreLocation
//import Foundation
//
//@AppIntent(schema: .journal.createEntry)
//struct AddTaskIntent {
//    static var title: LocalizedStringResource { "Add Task" }
//    static var description: IntentDescription { "Adds a task to Bullet Journal." }
//    static var openAppWhenRun: Bool { false }
//
//    var message: AttributedString
//    var title: String?
//    var entryDate: Date?
//    var location: CLPlacemark?
//
//    @Parameter(default: [])
//    var mediaItems: [IntentFile]
//
//    static var parameterSummary: some ParameterSummary {
//        Summary("Add \(\.$message)")
//    }
//
//    @MainActor
//    func perform() async throws -> some IntentResult & ReturnsValue<TaskEntity> & ProvidesDialog {
//        let taskTitle = String(message.characters).trimmingCharacters(in: .whitespacesAndNewlines)
//        let fallbackTitle = title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
//        let finalTitle = taskTitle.isEmpty ? fallbackTitle : taskTitle
//
//        guard !finalTitle.isEmpty else {
//            throw $message.needsValueError("What task would you like to add?")
//        }
//
//        let date = entryDate ?? .now
//        let task = TaskItem(
//            title: finalTitle,
//            scheduledDate: date
//        )
//
//        try await TaskModelContainer.makeStore().add(task: task)
//        let entity = TaskEntity.entity(from: task)
//        return .result(value: entity, dialog: "Added \(finalTitle).")
//    }
//}
//
//struct BulletJournalShortcuts: AppShortcutsProvider {
//    static var appShortcuts: [AppShortcut] {
//        AppShortcut(
//            intent: AddTaskIntent(),
//            phrases: [
//                "Add a task in \(.applicationName)",
//                "Create a task in \(.applicationName)",
//                "Add a journal entry in \(.applicationName)"
//            ],
//            shortTitle: "Add Task",
//            systemImageName: "checklist"
//        )
//    }
//}
