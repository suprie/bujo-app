import SwiftUI

struct TaskRowView: View {
    let task: TaskItem
    var onToggle: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            checkbox

            VStack(alignment: .leading, spacing: 2) {
                Text(task.title)
                    .font(.system(size: 17, weight: .regular))
                    .foregroundStyle(OnyxPalette.onSurface)
                    .strikethrough(task.isCompleted, color: OnyxPalette.secondaryText)
                    .lineLimit(2)

                if task.ageInDays > 0 {
                    Text("\(task.ageInDays) day\(task.ageInDays == 1 ? "" : "s") old")
                        .font(.system(size: 12))
                        .foregroundStyle(OnyxPalette.secondaryText)
                }
            }

            Spacer()

            if task.migrationCount > 0 {
                HStack(spacing: 3) {
                    Image(systemName: "arrow.triangle.branch")
                        .font(.system(size: 10))
                    Text("\(task.migrationCount)")
                        .font(.system(size: 11))
                }
                .foregroundStyle(task.needsReflection ? OnyxPalette.priorityHigh : OnyxPalette.priorityMedium)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(
                    (task.needsReflection ? OnyxPalette.priorityHigh : OnyxPalette.priorityMedium).opacity(0.12)
                )
                .clipShape(Capsule())
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .opacity(task.isCompleted ? 0.40 : 1.0)
        .background(Color.clear)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(OnyxPalette.outlineVariant.opacity(0.30))
                .frame(height: 0.5)
        }
    }

    private var checkbox: some View {
        Button {
            let impact = UIImpactFeedbackGenerator(style: .light)
            impact.impactOccurred()
            onToggle()
        } label: {
            ZStack {
                Circle()
                    .stroke(task.isCompleted ? OnyxPalette.primary : OnyxPalette.outline, lineWidth: 1.5)
                    .frame(width: 22, height: 22)

                if task.isCompleted {
                    Circle()
                        .fill(OnyxPalette.primary)
                        .frame(width: 22, height: 22)

                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(OnyxPalette.onSurface)
                }
            }
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.2), value: task.isCompleted)
    }
}
