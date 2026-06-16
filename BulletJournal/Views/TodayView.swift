import SwiftData
import SwiftUI

struct TodayView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = TaskViewModel()
    @State private var editingTask: TaskItem?
    @StateObject private var keyboard = KeyboardObserver()

    @State private var quickAddText = ""
    @FocusState private var isInputFocused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                header

                mainView(viewModel: viewModel)
                    .frame(maxWidth: .infinity)

                quickAddBar
            }
            .background(OnyxPalette.background)
            .alert("Error", isPresented: errorBinding) {
                Button("OK") { viewModel.dismissError() }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
            .sheet(item: $editingTask) { task in
                TaskDetailView(task: task) { title, note in
                    viewModel.updateTaskSync(task, title: title, note: note)
                }
            }
            .onAppear {
                viewModel.configure(with: modelContext)
            }
            .onChange(of: modelContext) { _, newContext in
                viewModel.configure(with: newContext)
            }
        }
    }

    @ViewBuilder
    private func mainView(viewModel: TaskViewModel) -> some View {
        if viewModel.showReviewFlow {
            DailyReviewView(viewModel: viewModel)
        } else if viewModel.todayTasks.isEmpty && viewModel.completedTodayTasks.isEmpty
            && quickAddText.isEmpty
        {
            emptyState
        } else {
            taskList
        }
    }

    private var errorBinding: Binding<Bool> {
        Binding<Bool>(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.dismissError() } }
        )
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(Date.now, format: .dateTime.weekday(.wide).month(.wide).day())
                .font(.system(size: 15))
                .foregroundStyle(OnyxPalette.secondaryText)

            Text("Today")
                .font(.system(size: 32, weight: .bold))
                .foregroundStyle(OnyxPalette.onSurface)

            if viewModel.totalActiveCount > 0 {
                Text(
                    "\(viewModel.totalActiveCount) task\(viewModel.totalActiveCount == 1 ? "" : "s")"
                )
                .font(.system(size: 13))
                .foregroundStyle(OnyxPalette.secondaryText)
                .padding(.top, 2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 8)
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 24) {
            Spacer()
            ZStack {
                Circle()
                    .fill(OnyxPalette.primary.opacity(0.08))
                    .frame(width: 120, height: 120)
                Image(systemName: "sun.max")
                    .font(.system(size: 36))
                    .foregroundStyle(OnyxPalette.primary.opacity(0.5))
            }
            VStack(spacing: 6) {
                Text("No tasks yet")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(OnyxPalette.onSurface)
                Text("Type below to add your first task for today.")
                    .font(.system(size: 15))
                    .foregroundStyle(OnyxPalette.secondaryText)
            }
            Spacer()
        }
    }

    // MARK: - Task List

    private var taskList: some View {
        ScrollView {
            VStack(spacing: 0) {
                if !viewModel.todayTasks.isEmpty {
                    VStack(spacing: 0) {
                        ForEach(viewModel.todayTasks) { task in
                            TaskRowView(
                                task: task,
                                onToggle: {
                                    performToggle(task)
                                }
                            )
                            .contentShape(.rect)
                            .onTapGesture { editingTask = task }
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    performDelete(task)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }

                    if !viewModel.completedTodayTasks.isEmpty {
                        Rectangle()
                            .fill(OnyxPalette.surfaceHigh)
                            .frame(height: 1)
                            .padding(.vertical, 24)
                    }
                }

                if !viewModel.completedTodayTasks.isEmpty {
                    Text("Done")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(OnyxPalette.secondaryText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.bottom, 6)
                        .padding(.horizontal, 16)

                    VStack(spacing: 0) {
                        ForEach(viewModel.completedTodayTasks) { task in
                            TaskRowView(
                                task: task,
                                onToggle: {
                                    performToggle(task)
                                }
                            )
                            .contentShape(.rect)
                            .onTapGesture { editingTask = task }
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    performDelete(task)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }
            .padding(.top, 4)
            .padding(.bottom, 12)
        }
    }

    // MARK: - Quick Add

    private var quickAddBar: some View {
        HStack(spacing: 10) {
            TextField("Add a task", text: $quickAddText)
                .font(.system(size: 17))
                .foregroundStyle(OnyxPalette.onSurface)
                .focused($isInputFocused)
                .onSubmit { addTask() }

            if !quickAddText.isEmpty {
                Button {
                    addTask()
                } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(OnyxPalette.primary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(OnyxPalette.surface)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(OnyxPalette.outlineVariant.opacity(0.30))
                .frame(height: 0.5)
        }
    }

    private func addTask() {
        let trimmed = quickAddText.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        let impact = UIImpactFeedbackGenerator(style: .medium)
        impact.impactOccurred()
        viewModel.addTaskSync(title: trimmed)
        quickAddText = ""
        isInputFocused = true
    }

    private func performToggle(_ task: TaskItem) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
            viewModel.toggleCompleteSync(task)
        }
    }

    private func performDelete(_ task: TaskItem) {
        withAnimation {
            viewModel.deleteTaskSync(task)
        }
    }
}

#Preview {
    TodayView()
        .modelContainer(for: TaskItem.self, inMemory: true)
}
