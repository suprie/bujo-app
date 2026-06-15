import SwiftUI
import SwiftData

struct ArchiveView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = TaskViewModel()

    var body: some View {
        NavigationStack {
            ZStack {
                OnyxPalette.background
                    .ignoresSafeArea()

                if viewModel.archivedTasks.isEmpty {
                    emptyState
                } else {
                    archiveList
                }
            }
            .navigationTitle("Archive")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                viewModel.configure(with: modelContext)
                viewModel.refreshArchivedSync()
            }
            .onChange(of: modelContext) { _, newContext in
                viewModel.configure(with: newContext)
                viewModel.refreshArchivedSync()
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 24) {
            Spacer()

            ZStack {
                Circle()
                    .fill(OnyxPalette.primary.opacity(0.08))
                    .frame(width: 120, height: 120)

                Image(systemName: "archivebox")
                    .font(.system(size: 36))
                    .foregroundStyle(OnyxPalette.primary.opacity(0.5))
            }

            VStack(spacing: 6) {
                Text("Archive is empty")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(OnyxPalette.onSurface)

                Text("Tasks you archive will appear here.\nYou can restore them anytime.")
                    .font(.system(size: 15))
                    .foregroundStyle(OnyxPalette.secondaryText)
                    .multilineTextAlignment(.center)
            }

            Spacer()
        }
    }

    private var archiveList: some View {
        ScrollView {
            VStack(spacing: 0) {
                ForEach(viewModel.archivedTasks) { task in
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(task.title)
                                .font(.system(size: 17, weight: .regular))
                                .foregroundStyle(OnyxPalette.onSurface)
                                .lineLimit(2)

                            if task.ageInDays > 0 {
                                Text("\(task.ageInDays) day\(task.ageInDays == 1 ? "" : "s") old")
                                    .font(.system(size: 12))
                                    .foregroundStyle(OnyxPalette.secondaryText)
                            }

                            if let archived = task.archivedAt {
                                Text("Archived \(archived.shortDateString)")
                                    .font(.system(size: 12))
                                    .foregroundStyle(OnyxPalette.secondaryText)
                            }
                        }

                        Spacer()

                        Button {
                            withAnimation {
                                viewModel.restoreTaskSync(task)
                            }
                        } label: {
                            Text("Restore")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(OnyxPalette.primary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(OnyxPalette.primary.opacity(0.12))
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .overlay(alignment: .bottom) {
                        Rectangle()
                            .fill(OnyxPalette.outlineVariant.opacity(0.30))
                            .frame(height: 0.5)
                    }
                }
            }
            .padding(.top, 8)
        }
    }
}
