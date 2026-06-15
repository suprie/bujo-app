import SwiftUI
import SwiftData

struct TaskDetailView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var title: String
    @State private var note: String

    let task: TaskItem
    var onSave: (String, String) -> Void

    init(task: TaskItem, onSave: @escaping (String, String) -> Void) {
        self.task = task
        self.onSave = onSave
        _title = State(initialValue: task.title)
        _note = State(initialValue: task.note)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Title", text: $title)
                        .font(.system(size: 17))
                        .foregroundStyle(OnyxPalette.onSurface)

                    TextField("Note", text: $note, axis: .vertical)
                        .font(.system(size: 15))
                        .foregroundStyle(OnyxPalette.onSurface)
                        .lineLimit(3...6)
                }
                .listRowBackground(OnyxPalette.surface)

                Section {
                    LabeledContent("Created", value: task.createdAt, format: .dateTime)
                        .font(.system(size: 13))
                        .foregroundStyle(OnyxPalette.secondaryText)

                    if task.ageInDays > 0 {
                        LabeledContent("Age", value: "\(task.ageInDays) day\(task.ageInDays == 1 ? "" : "s")")
                            .font(.system(size: 13))
                            .foregroundStyle(OnyxPalette.secondaryText)
                    }

                    if task.migrationCount > 0 {
                        LabeledContent("Times carried", value: "\(task.migrationCount)")
                            .font(.system(size: 13))
                            .foregroundStyle(task.needsReflection ? OnyxPalette.priorityHigh : OnyxPalette.priorityMedium)
                    }

                    if let completed = task.completedAt {
                        LabeledContent("Completed", value: completed, format: .dateTime)
                            .font(.system(size: 13))
                            .foregroundStyle(OnyxPalette.secondaryText)
                    }
                }
                .listRowBackground(OnyxPalette.surface)
            }
            .scrollContentBackground(.hidden)
            .background(OnyxPalette.background)
            .navigationTitle("Edit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(title, note)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}
