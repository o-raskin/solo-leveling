import SwiftData
import SwiftUI

struct PenaltyReportView: View {
    private enum ReportType: String, CaseIterable, Identifiable {
        case missedStrengthTraining
        case missedCardioTraining
        case manual

        var id: Self {
            self
        }

        var title: String {
            switch self {
            case .missedStrengthTraining: "Missed strength session"
            case .missedCardioTraining: "Missed cardio session"
            case .manual: "Manual report"
            }
        }

        var symbol: String {
            switch self {
            case .missedStrengthTraining: "dumbbell"
            case .missedCardioTraining: "heart"
            case .manual: "exclamationmark.triangle"
            }
        }
    }

    private struct Preview {
        let levelXP: Int
        let debt: Int
        let trainingXPModifier: Double
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]
    @State private var reportType = ReportType.missedStrengthTraining
    @State private var note = ""
    @State private var showNote = false
    @State private var showConfirmation = false
    @State private var showSaveError = false
    @FocusState private var isNoteFocused: Bool

    private var profile: UserProfile? {
        profiles.first
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AppTheme.Spacing.xl) {
                    VStack(alignment: .leading, spacing: AppTheme.Spacing.s) {
                        Text("Log a rest day for a planned break or recovery.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textSecondary)
                        SectionHeader(title: "Report type", tint: AppTheme.danger)
                        VStack(spacing: 0) {
                            ForEach(ReportType.allCases) { type in
                                if type != ReportType.allCases.first {
                                    Divider()
                                }
                                typeRow(type)
                            }
                        }
                        .hunterPanel(padding: AppTheme.Spacing.s)
                    }

                    if let profile {
                        effects(for: profile)
                    }

                    DisclosureGroup("Add a note", isExpanded: $showNote) {
                        TextField("Optional note", text: $note, axis: .vertical)
                            .focused($isNoteFocused)
                            .textFieldStyle(.plain)
                            .foregroundStyle(AppTheme.textPrimary)
                            .lineLimit(1 ... 4)
                            .padding(.top, AppTheme.Spacing.s)
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .tint(AppTheme.danger)
                    .hunterPanel(padding: AppTheme.Spacing.m)
                }
                .hunterScreenPadding()
            }
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                PrimaryActionButton(title: "Review penalty", systemImage: "exclamationmark.triangle", tint: AppTheme.danger) {
                    isNoteFocused = false
                    showConfirmation = true
                }
                .disabled(profile == nil)
                .accessibilityIdentifier("submitPenaltyButton")
                .hunterScreenPadding(vertical: AppTheme.Spacing.s)
                .background(.bar)
            }
            .hunterDetailScreen(title: "Penalty Report")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { isNoteFocused = false }
                }
            }
            .alert("Apply penalty?", isPresented: $showConfirmation, presenting: profile) { profile in
                Button("Cancel", role: .cancel) {}
                Button("Apply penalty", role: .destructive) { save(for: profile) }
            } message: { profile in
                let after = preview(for: profile)
                Text("The report leaves you with \(after.levelXP.formatted()) XP at this level and sets penalty debt to \(after.debt.formatted()) out of 5. You can undo the report in History.")
            }
            .alert("Couldn’t save report", isPresented: $showSaveError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Try again to save your report.")
            }
        }
        .presentationBackground(AppTheme.abyss)
    }

    private func typeRow(_ type: ReportType) -> some View {
        let isSelected = type == reportType
        return Button {
            HapticFeedback.selection()
            reportType = type
        } label: {
            HStack(spacing: AppTheme.Spacing.m) {
                IconBadge(systemImage: type.symbol, tint: isSelected ? AppTheme.danger : AppTheme.textMuted, size: 32)
                Text(type.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer(minLength: 0)
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.body)
                    .foregroundStyle(isSelected ? AppTheme.danger : AppTheme.textMuted)
                    .accessibilityHidden(true)
            }
            .padding(AppTheme.Spacing.s)
            .frame(minHeight: 44)
            .background(isSelected ? AppTheme.danger.opacity(0.09) : .clear, in: RoundedRectangle(cornerRadius: AppTheme.Radius.tile))
            .contentShape(Rectangle())
        }
        .buttonStyle(HunterPressStyle(scale: 1))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func effects(for profile: UserProfile) -> some View {
        let after = preview(for: profile)
        let percent = FloatingPointFormatStyle<Double>.Percent().precision(.fractionLength(0))
        let previousRate = profile.disciplineModifier.formatted(percent)
        let nextRate = after.trainingXPModifier.formatted(percent)

        return VStack(alignment: .leading, spacing: AppTheme.Spacing.s) {
            SectionHeader(title: "Before and after", tint: AppTheme.danger)
            VStack(alignment: .leading, spacing: AppTheme.Spacing.m) {
                DetailRow(title: "Current level XP", value: "\(profile.currentXP.formatted()) → \(after.levelXP.formatted())", tint: AppTheme.danger)
                DetailRow(title: "Penalty debt", value: "\(profile.penaltyDebt.formatted()) → \(after.debt.formatted())")
                DetailRow(title: "Training XP rate", value: "\(previousRate) → \(nextRate)")
                Text("Future workouts repay debt with the reward tokens they earn.")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }
            .hunterPanel(tint: AppTheme.danger)
        }
    }

    private func preview(for profile: UserProfile) -> Preview {
        let xpDelta = ProgressionService.penaltyXP(level: profile.level, penaltyDebt: profile.penaltyDebt, type: reportType.rawValue)
        return Preview(
            levelXP: max(0, profile.currentXP + xpDelta),
            debt: min(profile.penaltyDebt + 1, 5),
            trainingXPModifier: max(0.60, profile.disciplineModifier - 0.15)
        )
    }

    private func save(for profile: UserProfile) {
        let previous = (xp: profile.currentXP, debt: profile.penaltyDebt, modifier: profile.disciplineModifier, rank: profile.rankCode)
        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        let reason = trimmedNote.isEmpty ? reportType.title : trimmedNote
        let xpPenalty = ProgressionService.applyPenalty(to: profile, type: reportType.rawValue)
        let penalty = PenaltyReport(reason: reason, penaltyType: reportType.rawValue, xpPenalty: xpPenalty, penaltyDebtAdded: 1)
        let log = ActivityLog(
            type: ActivityLogType.penaltyReported.rawValue,
            title: reportType.title,
            details: reason,
            sourceType: ActivitySourceType.penalty.rawValue,
            sourceID: penalty.id.uuidString,
            xpDelta: xpPenalty,
            tokenDelta: 0
        )
        modelContext.insert(penalty)
        modelContext.insert(log)

        do {
            try modelContext.save()
        } catch {
            modelContext.delete(log)
            modelContext.delete(penalty)
            profile.currentXP = previous.xp
            profile.penaltyDebt = previous.debt
            profile.disciplineModifier = previous.modifier
            profile.rankCode = previous.rank
            showSaveError = true
            return
        }

        HapticFeedback.warning()
        SystemToastCenter.shared.show(
            SystemToast(title: "Penalty applied", message: reason, icon: "exclamationmark.triangle.fill", tint: AppTheme.danger, xp: profile.currentXP - previous.xp)
        )
        dismiss()
    }
}
