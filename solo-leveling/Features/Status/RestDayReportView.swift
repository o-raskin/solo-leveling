import SwiftData
import SwiftUI

struct RestDayReportView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var note = ""
    @State private var showNote = false
    @State private var showSaveError = false
    @FocusState private var isNoteFocused: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AppTheme.Spacing.l) {
                    HStack(alignment: .top, spacing: AppTheme.Spacing.m) {
                        IconBadge(systemImage: "moon", tint: AppTheme.rest)
                        VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
                            Text("Keep your streak on a rest day")
                                .font(.headline)
                                .foregroundStyle(AppTheme.textPrimary)
                            Text("Your weekly training goals still apply.")
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .hunterPanel(tint: AppTheme.rest)

                    DisclosureGroup("Add a note", isExpanded: $showNote) {
                        TextField("Optional note", text: $note, axis: .vertical)
                            .focused($isNoteFocused)
                            .textFieldStyle(.plain)
                            .font(.body)
                            .foregroundStyle(AppTheme.textPrimary)
                            .lineLimit(1 ... 4)
                            .padding(.top, AppTheme.Spacing.s)
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .tint(AppTheme.rest)
                    .hunterPanel(padding: AppTheme.Spacing.m)
                }
                .hunterScreenPadding()
            }
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                PrimaryActionButton(title: "Log rest day", systemImage: "moon", tint: AppTheme.rest) {
                    isNoteFocused = false
                    save()
                }
                .accessibilityIdentifier("confirmRestDayButton")
                .hunterScreenPadding(vertical: AppTheme.Spacing.s)
                .background(.bar)
            }
            .hunterDetailScreen(title: "Rest day")
            .alert("Couldn’t log rest day", isPresented: $showSaveError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Try again to save your recovery day.")
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        HapticFeedback.lightImpact()
                        dismiss()
                    }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { isNoteFocused = false }
                }
            }
        }
        .presentationBackground(AppTheme.abyss)
    }

    private func save() {
        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        let log = ActivityLog(
            type: ActivityLogType.restDay.rawValue,
            title: "Rest day",
            details: trimmedNote.isEmpty ? "Recovery day" : trimmedNote,
            xpDelta: 0,
            tokenDelta: 0
        )
        modelContext.insert(log)
        do {
            try modelContext.save()
        } catch {
            modelContext.delete(log)
            showSaveError = true
            return
        }
        HapticFeedback.success()
        SystemToastCenter.shared.show(
            SystemToast(title: "Rest day logged", message: "Recovery counts toward your streak.", icon: "moon.fill", tint: AppTheme.rest)
        )
        dismiss()
    }
}
