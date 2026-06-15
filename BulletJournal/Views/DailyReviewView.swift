import SwiftUI

struct DailyReviewView: View {
    var viewModel: TaskViewModel
    @State private var showReflectionPrompt = false
    @State private var showDatePicker = false
    @State private var pendingAction: ReviewAction?
    @State private var pendingScheduleDate: Date?
    @State private var scheduleDate = Date.now

    var body: some View {
        ZStack {
            OnyxPalette.background.ignoresSafeArea()

            VStack(spacing: 0) {
                reviewHeader

                if let task = viewModel.currentReviewTask {
                    Spacer()

                    reviewCard(task: task)

                    Spacer()

                    actionButtons
                        .padding(.horizontal, 24)

                    swipeHint
                        .padding(.top, 20)
                } else if viewModel.isReviewCompleted {
                    reviewCompleteView
                }

                skipButton
                    .padding(.top, 16)
                    .padding(.bottom, 32)
            }
        }
        .sheet(isPresented: $showReflectionPrompt) {
            if let task = viewModel.currentReviewTask {
                ReflectionPromptView(task: task) { reason, note in
                    if let action = pendingAction {
                        viewModel.processReviewWithReflectionSync(
                            action: action,
                            reason: reason,
                            note: note,
                            scheduledTo: pendingScheduleDate
                        )
                        pendingScheduleDate = nil
                    }
                    showReflectionPrompt = false
                }
            }
        }
        .sheet(isPresented: $showDatePicker) {
            scheduleDatePicker
        }
    }

    // MARK: - Header

    private var reviewHeader: some View {
        VStack(spacing: 4) {
            Text("Morning Review")
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(OnyxPalette.onSurface)

            if !viewModel.carryOverTasks.isEmpty {
                let progress = viewModel.reviewProgress
                Text("\(progress.current) of \(progress.total) tasks")
                    .font(.system(size: 15))
                    .foregroundStyle(OnyxPalette.secondaryText)

                ProgressView(value: Double(progress.current), total: Double(progress.total))
                    .tint(OnyxPalette.primary)
                    .padding(.horizontal, 40)
                    .padding(.top, 8)
            }
        }
        .padding(.top, 40)
        .padding(.bottom, 16)
    }

    // MARK: - Review Card

    private func reviewCard(task: TaskItem) -> some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(OnyxPalette.outline, lineWidth: 2)
                    .frame(width: 64, height: 64)

                Circle()
                    .fill(OnyxPalette.surface)
                    .frame(width: 60, height: 60)

                Image(systemName: "circle")
                    .font(.system(size: 24))
                    .foregroundStyle(OnyxPalette.primary)
            }

            Text(task.title)
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(OnyxPalette.onSurface)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)

            VStack(spacing: 6) {
                ageBadge(days: task.ageInDays)
                migrationBadge(count: task.migrationCount)
            }
        }
        .padding(32)
        .frame(maxWidth: 320)
        .background(OnyxPalette.surface)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(OnyxPalette.outlineVariant, lineWidth: 1)
        )
        .padding(.horizontal, 24)
    }

    private func ageBadge(days: Int) -> some View {
        HStack(spacing: 4) {
            Image(systemName: "clock")
                .font(.caption2)
            Text("Created \(days) day\(days == 1 ? "" : "s") ago")
                .font(.system(size: 13))
        }
        .foregroundStyle(OnyxPalette.secondaryText)
    }

    private func migrationBadge(count: Int) -> some View {
        HStack(spacing: 4) {
            Image(systemName: "arrow.triangle.branch")
                .font(.caption2)
            Text("Migrated \(count) time\(count == 1 ? "" : "s")")
                .font(.system(size: 13))
        }
        .foregroundStyle(count >= 3 ? OnyxPalette.priorityHigh : OnyxPalette.priorityMedium)
    }

    // MARK: - Action Buttons

    private var actionButtons: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                reviewButton(
                    title: "Today",
                    icon: "sun.max",
                    color: OnyxPalette.primary,
                    action: .keepForToday
                )

                reviewButton(
                    title: "Later",
                    icon: "calendar.badge.clock",
                    color: OnyxPalette.priorityMedium,
                    action: .scheduleLater
                )
            }

            HStack(spacing: 12) {
                reviewButton(
                    title: "Archive",
                    icon: "archivebox",
                    color: OnyxPalette.secondaryText,
                    action: .archive
                )

                reviewButton(
                    title: "Delete",
                    icon: "trash",
                    color: OnyxPalette.error,
                    action: .delete
                )
            }
        }
    }

    private func reviewButton(title: String, icon: String, color: Color, action: ReviewAction) -> some View {
        Button {
            handleReviewAction(action)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 14))
                Text(title)
                    .font(.system(size: 15, weight: .medium))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(color.opacity(0.15))
            .foregroundStyle(color)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }

    private var swipeHint: some View {
        HStack(spacing: 24) {
            swipeHintItem(
                icon: "arrow.right",
                label: "Today",
                color: OnyxPalette.primary
            )
            swipeHintItem(
                icon: "arrow.up",
                label: "Later",
                color: OnyxPalette.priorityMedium
            )
            swipeHintItem(
                icon: "arrow.left",
                label: "Archive",
                color: OnyxPalette.secondaryText
            )
            swipeHintItem(
                icon: "arrow.down",
                label: "Delete",
                color: OnyxPalette.error
            )
        }
        .padding(.horizontal, 24)
    }

    private func swipeHintItem(icon: String, label: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 12))
            Text(label)
                .font(.system(size: 11))
        }
        .foregroundStyle(color.opacity(0.6))
    }

    // MARK: - Skip

    private var skipButton: some View {
        Button {
            viewModel.skipReview()
        } label: {
            Text("Skip Review")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(OnyxPalette.secondaryText)
                .underline()
        }
        .buttonStyle(.plain)
    }

    // MARK: - Actions

    private func handleReviewAction(_ action: ReviewAction) {
        guard let task = viewModel.currentReviewTask else { return }

        if action == .scheduleLater {
            pendingAction = action
            showDatePicker = true
        } else if task.needsReflection {
            pendingAction = action
            showReflectionPrompt = true
        } else {
            viewModel.processReviewSync(action: action)
        }
    }

    // MARK: - Date Picker

    private var scheduleDatePicker: some View {
        NavigationStack {
            VStack(spacing: 20) {
                DatePicker(
                    "Schedule for",
                    selection: $scheduleDate,
                    in: Date.now...,
                    displayedComponents: .date
                )
                .datePickerStyle(.graphical)
                .tint(OnyxPalette.primary)
                .colorScheme(.dark)

                Button {
                    if let action = pendingAction, let task = viewModel.currentReviewTask {
                        pendingScheduleDate = scheduleDate
                        if task.needsReflection {
                            showReflectionPrompt = true
                        } else {
                            viewModel.processReviewWithReflectionSync(
                                action: action,
                                reason: "scheduled",
                                note: "",
                                scheduledTo: scheduleDate
                            )
                            pendingScheduleDate = nil
                        }
                        showDatePicker = false
                    }
                } label: {
                    Text("Schedule")
                        .font(.system(size: 17, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(OnyxPalette.primary)
                        .foregroundStyle(OnyxPalette.background)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 16)
            }
            .padding(.top, 20)
            .background(OnyxPalette.background)
            .navigationTitle("Schedule Later")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        pendingAction = nil
                        pendingScheduleDate = nil
                        showDatePicker = false
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }

    // MARK: - Complete

    private var reviewCompleteView: some View {
        VStack(spacing: 24) {
            Spacer()

            ZStack {
                Circle()
                    .fill(OnyxPalette.primary.opacity(0.08))
                    .frame(width: 120, height: 120)

                Image(systemName: "checkmark.circle")
                    .font(.system(size: 40))
                    .foregroundStyle(OnyxPalette.primary)
            }

            Text("All caught up!")
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(OnyxPalette.onSurface)

            Text("You've reviewed all carry-over tasks.\nHere's to a focused day.")
                .font(.system(size: 15))
                .foregroundStyle(OnyxPalette.secondaryText)
                .multilineTextAlignment(.center)

            Spacer()
        }
    }
}

// MARK: - Reflection Prompt

struct ReflectionPromptView: View {
    let task: TaskItem
    var onComplete: (String, String) -> Void

    @State private var selectedReason: PostponementReason = .tooBig
    @State private var note = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Icon
                    ZStack {
                        Circle()
                            .fill(OnyxPalette.priorityHigh.opacity(0.1))
                            .frame(width: 80, height: 80)

                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 32))
                            .foregroundStyle(OnyxPalette.priorityHigh)
                    }
                    .padding(.top, 24)

                    // Message
                    Text("You have postponed this task\nmultiple times. Why?")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(OnyxPalette.onSurface)
                        .multilineTextAlignment(.center)

                    Text(task.title)
                        .font(.system(size: 15))
                        .foregroundStyle(OnyxPalette.secondaryText)

                    // Reason options
                    VStack(spacing: 0) {
                        ForEach(PostponementReason.allCases, id: \.self) { reason in
                            Button {
                                selectedReason = reason
                            } label: {
                                HStack {
                                    Text(reason.label)
                                        .font(.system(size: 16))
                                        .foregroundStyle(OnyxPalette.onSurface)

                                    Spacer()

                                    if selectedReason == reason {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(OnyxPalette.primary)
                                    } else {
                                        Image(systemName: "circle")
                                            .foregroundStyle(OnyxPalette.outline)
                                    }
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 14)
                            }
                            .buttonStyle(.plain)

                            if reason != PostponementReason.allCases.last {
                                Rectangle()
                                    .fill(OnyxPalette.outlineVariant.opacity(0.3))
                                    .frame(height: 0.5)
                                    .padding(.leading, 16)
                            }
                        }
                    }
                    .background(OnyxPalette.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .padding(.horizontal, 16)

                    // Optional note
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Note (optional)")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(OnyxPalette.secondaryText)

                        TextEditor(text: $note)
                            .font(.system(size: 15))
                            .foregroundStyle(OnyxPalette.onSurface)
                            .scrollContentBackground(.hidden)
                            .frame(height: 80)
                            .padding(12)
                            .background(OnyxPalette.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .padding(.horizontal, 16)
                }
            }
            .background(OnyxPalette.background)
            .navigationTitle("Reflection")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Continue") {
                        onComplete(selectedReason.rawValue, note)
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }
}
