import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct ProfileSettingsView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.modelContext) private var modelContext
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("dailyReminderEnabled") private var dailyReminderEnabled = false
    @AppStorage("dailyReminderHour") private var dailyReminderHour = 23
    @AppStorage("dailyReminderMinute") private var dailyReminderMinute = 0
    @AppStorage(RestTimerContext.durationStorageKey) private var restTimerSeconds = Int(RestTimerContext.defaultDuration)
    @AppStorage(HapticFeedback.enabledStorageKey) private var hapticsEnabled = true
    @State private var notificationAuthorization: DailyReminderAuthorizationState?
    @State private var exportDocument = ProgressExportDocument()
    @State private var showExporter = false
    @State private var showImporter = false
    @State private var showResetSheet = false
    @State private var errorTitle = ""
    @State private var errorMessage = ""
    @State private var showError = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppTheme.Spacing.section) {
                workoutSettings
                reminderSettings
                backupSettings
                maintenanceSettings
                if let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String {
                    Text("Shadow Fit \(version)")
                        .font(.footnote)
                        .foregroundStyle(AppTheme.textMuted)
                        .frame(maxWidth: .infinity)
                }
            }
            .hunterScreenPadding()
        }
        .hunterDetailScreen(title: "Settings")
        .fileExporter(
            isPresented: $showExporter,
            document: exportDocument,
            contentType: .json,
            defaultFilename: exportFilename
        ) { result in
            switch result {
            case .success:
                showSuccess("Progress exported")
            case let .failure(error):
                showFailure("Export failed", error: error)
            }
        }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json], allowsMultipleSelection: false) {
            importProgress($0)
        }
        .sheet(isPresented: $showResetSheet) {
            ResetProgressSheet(onConfirm: resetAllProgress)
        }
        .alert(errorTitle, isPresented: $showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage)
        }
        .task(id: reminderConfigurationID) {
            guard scenePhase == .active else { return }
            let state = await DailyReminderNotificationService.sync(
                enabled: dailyReminderEnabled,
                hour: dailyReminderHour,
                minute: dailyReminderMinute
            )
            guard !Task.isCancelled else { return }
            notificationAuthorization = state
        }
    }

    private var workoutSettings: some View {
        let restLayout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppTheme.Spacing.s))
            : AnyLayout(HStackLayout(spacing: AppTheme.Spacing.m))
        return VStack(alignment: .leading, spacing: AppTheme.Spacing.m) {
            SectionHeader(title: "Workout Preferences", tint: AppTheme.blue)
            VStack(spacing: AppTheme.Spacing.m) {
                restLayout {
                    settingLabel("Rest timer", subtitle: "Default between sets", icon: "timer")
                        .accessibilityHidden(true)
                    Picker("Rest timer", selection: $restTimerSeconds) {
                        ForEach([60, 90, 120, 150, 180, 240], id: \.self) { seconds in
                            Text(Duration.seconds(seconds).formatted(.units(allowed: [.minutes, .seconds], width: .abbreviated)))
                                .tag(seconds)
                        }
                    }
                    .pickerStyle(.menu)
                    .labelsHidden()
                    .tint(AppTheme.cyan)
                    .accessibilityHint("Sets the default rest between sets")
                    .accessibilityIdentifier("restTimerPicker")
                }

                Divider().overlay(AppTheme.hairline)

                Toggle(isOn: $hapticsEnabled) {
                    settingLabel("Haptics", subtitle: "Taps, sets and rewards", icon: "iphone.radiowaves.left.and.right")
                }
                .tint(AppTheme.cyan)
            }
            .hunterPanel(tint: AppTheme.blue)
        }
    }

    private var reminderSettings: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.m) {
            SectionHeader(title: "Notifications", tint: AppTheme.cyan)
            VStack(alignment: .leading, spacing: AppTheme.Spacing.m) {
                Toggle(isOn: $dailyReminderEnabled) {
                    settingLabel("Daily reminder", subtitle: "Check today's plan", icon: "bell")
                }
                .tint(AppTheme.cyan)

                if dailyReminderEnabled {
                    Divider().overlay(AppTheme.hairline)
                    DatePicker("Reminder time", selection: reminderTimeBinding, displayedComponents: .hourAndMinute)
                        .datePickerStyle(.compact)
                        .tint(AppTheme.cyan)
                }

                Divider().overlay(AppTheme.hairline)
                restTimerAlertSettings
            }
            .hunterPanel(tint: AppTheme.cyan)
        }
    }

    @ViewBuilder
    private var restTimerAlertSettings: some View {
        switch notificationAuthorization {
        case .some(.notDetermined):
            Button {
                Task {
                    await RestTimerNotificationService.requestAuthorizationIfNeeded()
                    notificationAuthorization = await DailyReminderNotificationService.authorizationState()
                }
            } label: {
                settingLabel("Enable Rest Timer Alerts", subtitle: "Get notified when a rest timer ends", icon: "bell.badge")
            }
            .buttonStyle(HunterPressStyle())
        case .some(.authorized):
            settingLabel("Rest timer alerts", subtitle: "On", icon: "bell.badge")
        case .some(.denied):
            settingLabel("Rest timer alerts", subtitle: "Blocked by iOS along with daily reminders", icon: "bell.slash", tint: AppTheme.danger)
            SecondaryActionButton(title: "Open Notification Settings", systemImage: "gearshape") {
                guard let url = URL(string: UIApplication.openNotificationSettingsURLString) else { return }
                openURL(url)
            }
        case nil:
            settingLabel("Rest timer alerts", subtitle: "Checking permission", icon: "bell")
        }
    }

    private var backupSettings: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.m) {
            SectionHeader(title: "Backups", tint: AppTheme.cyan)
            VStack(spacing: AppTheme.Spacing.s) {
                Button(action: exportProgress) {
                    settingLabel("Export Progress", subtitle: "Save a JSON backup", icon: "square.and.arrow.up")
                }
                .buttonStyle(HunterPressStyle())
                .accessibilityLabel("Export Progress")
                Divider().overlay(AppTheme.hairline)
                Button {
                    showImporter = true
                } label: {
                    settingLabel("Import Progress", subtitle: "Adds records and updates matching progress", icon: "square.and.arrow.down")
                }
                .buttonStyle(HunterPressStyle())
                .accessibilityIdentifier("importProgressButton")
            }
            .hunterPanel(tint: AppTheme.cyan)
        }
    }

    private var maintenanceSettings: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.m) {
            SectionHeader(title: "Progress Maintenance", tint: AppTheme.warning)
            VStack(spacing: AppTheme.Spacing.s) {
                Button(action: recalculateProgress) {
                    settingLabel("Recalculate Progress", subtitle: "Rebuild XP and token totals from saved activity", icon: "arrow.triangle.2.circlepath")
                }
                .buttonStyle(HunterPressStyle())
                Divider().overlay(AppTheme.hairline)
                Button(role: .destructive) {
                    showResetSheet = true
                } label: {
                    settingLabel("Reset Progress", subtitle: "Delete local progress and activity", icon: "trash", tint: AppTheme.danger)
                }
                .buttonStyle(HunterPressStyle())
                .accessibilityIdentifier("openResetProgressButton")
            }
            .hunterPanel(tint: AppTheme.warning)
        }
    }

    private func settingLabel(_ title: String, subtitle: String, icon: String, tint: Color = AppTheme.cyan) -> some View {
        HStack(spacing: AppTheme.Spacing.m) {
            IconBadge(systemImage: icon, tint: tint, size: 34)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .contentShape(Rectangle())
    }

    private var reminderConfigurationID: String {
        "\(scenePhase)-\(dailyReminderEnabled)-\(dailyReminderHour)-\(dailyReminderMinute)"
    }

    private var reminderTimeBinding: Binding<Date> {
        Binding(
            get: {
                Calendar.current.date(
                    bySettingHour: dailyReminderHour,
                    minute: dailyReminderMinute,
                    second: 0,
                    of: .now
                ) ?? .now
            },
            set: { value in
                let components = Calendar.current.dateComponents([.hour, .minute], from: value)
                dailyReminderHour = components.hour ?? 23
                dailyReminderMinute = components.minute ?? 0
            }
        )
    }

    private var exportFilename: String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd-HHmmss"
        return "shadowfit-progress-\(formatter.string(from: .now)).json"
    }

    private func exportProgress() {
        do {
            exportDocument = try ProgressExportService.document(modelContext: modelContext)
            showExporter = true
        } catch {
            showFailure("Export failed", error: error)
        }
    }

    private func recalculateProgress() {
        do {
            let result = try ProfileReconciliationService.recalculateLedger(modelContext: modelContext)
            let xp = result.xpDelta.formatted(.number.sign(strategy: .always()))
            let tokens = result.tokenDelta.formatted(.number.sign(strategy: .always()))
            showSuccess("Progress recalculated", details: "\(result.updatedRecords.formatted()) records updated. \(xp) XP, \(tokens) tokens.")
        } catch {
            showFailure("Recalculation failed", error: error)
        }
    }

    private func importProgress(_ result: Result<[URL], Error>) {
        do {
            guard let url = try result.get().first else { return }
            let hasAccess = url.startAccessingSecurityScopedResource()
            defer {
                if hasAccess {
                    url.stopAccessingSecurityScopedResource()
                }
            }
            let data = try Data(contentsOf: url)
            let payload = try ProgressExportService.payload(from: data)
            let summary = try ProgressExportService.applyImportedProgress(payload, modelContext: modelContext)
            showSuccess("Progress imported", details: "\(summary.totalRecords.formatted()) records updated.")
        } catch {
            showFailure("Import failed", error: error)
        }
    }

    private func resetAllProgress() throws {
        try ProgressResetService.reset(modelContext: modelContext)
        AppRouter.shared.draftDidChange()
        showSuccess("Progress reset")
    }

    private func showSuccess(_ title: String, details: String? = nil) {
        SystemToastCenter.shared.show(
            SystemToast(title: title, message: details, icon: "checkmark.circle.fill", tint: AppTheme.success),
            duration: .seconds(4)
        )
    }

    private func showFailure(_ title: String, error: Error) {
        guard (error as? CocoaError)?.code != .userCancelled else { return }
        errorTitle = title
        errorMessage = error.localizedDescription
        showError = true
    }
}

private struct ResetProgressSheet: View {
    @Environment(\.dismiss) private var dismiss
    @FocusState private var isFocused: Bool
    @State private var confirmation = ""
    @State private var errorMessage = ""
    @State private var showError = false
    let onConfirm: () throws -> Void

    private var canReset: Bool {
        confirmation == "RESET"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AppTheme.Spacing.l) {
                    Text("This deletes your saved workouts, activity history, mastery, penalties, XP and reward tokens. Export a backup first to keep a copy.")
                        .font(.body)
                        .foregroundStyle(AppTheme.textSecondary)
                    VStack(alignment: .leading, spacing: AppTheme.Spacing.s) {
                        Text("Type RESET to confirm")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.textPrimary)
                        TextField("Confirmation", text: $confirmation, prompt: Text("RESET"))
                            .font(.body.monospaced())
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                            .focused($isFocused)
                            .submitLabel(.done)
                            .onSubmit { isFocused = false }
                            .padding(12)
                            .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: AppTheme.Radius.tile))
                            .accessibilityIdentifier("resetProgressConfirmationField")
                    }
                    Button(role: .destructive) {
                        guard canReset else { return }
                        isFocused = false
                        do {
                            try onConfirm()
                            dismiss()
                        } catch {
                            errorMessage = error.localizedDescription
                            showError = true
                        }
                    } label: {
                        Text("Reset Progress")
                            .font(.headline)
                            .foregroundStyle(canReset ? AppTheme.void : AppTheme.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(12)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(
                                canReset ? AppTheme.danger : AppTheme.surface,
                                in: RoundedRectangle(cornerRadius: AppTheme.Radius.panel)
                            )
                    }
                    .buttonStyle(HunterPressStyle())
                    .disabled(!canReset)
                    .accessibilityIdentifier("confirmResetProgressButton")
                }
                .hunterScreenPadding(vertical: AppTheme.Spacing.l)
            }
            .scrollDismissesKeyboard(.interactively)
            .hunterDetailScreen(title: "Reset Progress")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .alert("Reset Failed", isPresented: $showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
        }
    }
}
