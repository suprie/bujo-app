import SwiftUI
import SwiftData

@main
struct BulletJournalApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(TaskModelContainer.shared)
    }
}
