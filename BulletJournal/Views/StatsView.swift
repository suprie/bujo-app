import SwiftUI
import SwiftData

struct StatsView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = TaskViewModel()

    var body: some View {
        NavigationStack {
            ZStack {
                OnyxPalette.background
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        statCard(
                            icon: "checkmark.circle",
                            value: "\(viewModel.tasksCompletedThisWeek)",
                            label: "Completed This Week"
                        )

                        statCard(
                            icon: "archivebox",
                            value: "\(viewModel.tasksArchivedThisWeek)",
                            label: "Archived This Week"
                        )

                        statCard(
                            icon: "clock",
                            value: averageAgeString,
                            label: "Avg Task Age"
                        )

                        if let reason = viewModel.commonPostponementReason {
                            statCard(
                                icon: "arrow.triangle.branch",
                                value: reason,
                                label: "Most Common Reason"
                            )
                        }
                    }
                    .padding(16)
                }
            }
            .navigationTitle("Statistics")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                viewModel.configure(with: modelContext)
            }
            .onChange(of: modelContext) { _, newContext in
                viewModel.configure(with: newContext)
            }
        }
    }

    private var averageAgeString: String {
        let days = viewModel.averageTaskAge
        if days == 0 { return "—" }
        if days < 1 { return "Less than a day" }
        let wholeDays = Int(days.rounded())
        return "\(wholeDays) day\(wholeDays == 1 ? "" : "s")"
    }

    private func statCard(icon: String, value: String, label: String) -> some View {
        HStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(OnyxPalette.primary.opacity(0.08))
                    .frame(width: 48, height: 48)

                Image(systemName: icon)
                    .font(.system(size: 20))
                    .foregroundStyle(OnyxPalette.primary)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(OnyxPalette.onSurface)

                Text(label)
                    .font(.system(size: 13))
                    .foregroundStyle(OnyxPalette.secondaryText)
            }

            Spacer()
        }
        .padding(16)
        .background(OnyxPalette.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}
