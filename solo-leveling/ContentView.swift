import SwiftUI
import SwiftData
import UniformTypeIdentifiers
import UIKit

struct ContentView: View {
    var body: some View {
        RootTabView()
    }
}

enum AppTheme {
    static let background = Color(red: 0.04, green: 0.05, blue: 0.10)
    static let surface = Color(red: 0.09, green: 0.10, blue: 0.18)
    static let elevatedSurface = Color(red: 0.12, green: 0.13, blue: 0.24)
    static let purple = Color(red: 0.55, green: 0.30, blue: 1.00)
    static let blue = Color(red: 0.18, green: 0.62, blue: 1.00)
    static let cyan = Color(red: 0.25, green: 0.92, blue: 1.00)
    static let warning = Color(red: 1.00, green: 0.67, blue: 0.24)
    static let textPrimary = Color.white
    static let textSecondary = Color.white.opacity(0.68)
    static let glowGradient = LinearGradient(colors: [purple, blue, cyan], startPoint: .leading, endPoint: .trailing)
    static let cardGradient = LinearGradient(colors: [elevatedSurface, surface], startPoint: .topLeading, endPoint: .bottomTrailing)
}

struct AppBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(
                ZStack {
                    AppTheme.background.ignoresSafeArea()
                    RadialGradient(colors: [AppTheme.purple.opacity(0.24), .clear], center: .topLeading, startRadius: 20, endRadius: 420).ignoresSafeArea()
                    RadialGradient(colors: [AppTheme.blue.opacity(0.16), .clear], center: .bottomTrailing, startRadius: 20, endRadius: 380).ignoresSafeArea()
                }
            )
            .preferredColorScheme(.dark)
    }
}

extension View {
    func shadowFitBackground() -> some View { modifier(AppBackground()) }

    func shadowFitCard() -> some View {
        padding(16)
            .background(AppTheme.cardGradient)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(AppTheme.purple.opacity(0.24), lineWidth: 1))
            .shadow(color: AppTheme.purple.opacity(0.16), radius: 14, y: 8)
    }

    func floatingSystemCard(tint: Color) -> some View {
        padding(14)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(AppTheme.elevatedSurface.opacity(0.98))
                    .overlay(AppTheme.glowGradient.opacity(0.10))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(tint.opacity(0.38), lineWidth: 1)
            )
            .shadow(color: tint.opacity(0.24), radius: 22, y: 10)
            .shadow(color: Color.black.opacity(0.42), radius: 22, y: 12)
    }
}

enum AppTab: Hashable {
    case dashboard
    case training
    case quests
    case calendar
    case profile
}

struct RootTabView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var selectedTab: AppTab = .dashboard

    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView(selectedTab: $selectedTab)
                .tabItem { Label("Dashboard", systemImage: "sparkles") }
                .tag(AppTab.dashboard)
            TrainingView()
                .tabItem { Label("Training", systemImage: "figure.strengthtraining.traditional") }
                .tag(AppTab.training)
            DailyQuestsView()
                .tabItem { Label("Quests", systemImage: "checklist") }
                .tag(AppTab.quests)
            CalendarLogView()
                .tabItem { Label("Calendar", systemImage: "calendar") }
                .tag(AppTab.calendar)
            ProfileView()
                .tabItem { Label("Profile", systemImage: "person.crop.circle.fill") }
                .tag(AppTab.profile)
        }
        .tint(AppTheme.cyan)
        .task { SeedDataService.seedIfNeeded(modelContext: modelContext) }
    }
}

struct RankBadgeView: View {
    let profile: UserProfile

    var body: some View {
        VStack(spacing: 5) {
            Image(systemName: ProgressionService.rankIcon(for: profile.rankCode))
                .font(.title2)
            Text("\(profile.rankCode)-Rank")
                .font(.headline.weight(.black))
            Text("Level \(profile.level)")
                .font(.caption.weight(.bold))
                .foregroundStyle(AppTheme.textSecondary)
        }
        .foregroundStyle(AppTheme.textPrimary)
        .frame(width: 104, height: 92)
        .background(AppTheme.glowGradient.opacity(0.88))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

struct XPProgressBar: View {
    let currentXP: Int
    let neededXP: Int
    private var progress: Double { neededXP > 0 ? min(Double(currentXP) / Double(neededXP), 1) : 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.10))
                    Capsule().fill(AppTheme.glowGradient).frame(width: max(proxy.size.width * progress, 8))
                }
            }
            .frame(height: 12)
            Text("\(currentXP) / \(neededXP) XP")
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.textSecondary)
        }
    }
}

struct StatCardView: View {
    let title: String
    let value: String
    let icon: String
    let tint: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(tint)
                .frame(width: 34, height: 34)
                .background(tint.opacity(0.16))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(value).font(.headline.weight(.black)).foregroundStyle(AppTheme.textPrimary)
                Text(title).font(.caption).foregroundStyle(AppTheme.textSecondary)
            }
            Spacer(minLength: 0)
        }
        .shadowFitCard()
    }
}

struct DashboardStatButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .brightness(configuration.isPressed ? 0.08 : 0)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.easeOut(duration: 0.06), value: configuration.isPressed)
    }
}

struct PrimaryActionButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.headline.weight(.black))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(.white)
        .background(AppTheme.glowGradient)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

struct RestDayDashboardButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: "moon.zzz.fill")
                    .font(.title3.weight(.black))
                    .foregroundStyle(AppTheme.cyan)
                    .frame(width: 42, height: 42)
                    .background(AppTheme.cyan.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                VStack(alignment: .leading, spacing: 3) {
                    Text("Mark Rest Day")
                        .font(.headline.weight(.black))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("Valid recovery day • no penalty")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.black))
                    .foregroundStyle(AppTheme.textSecondary)
            }
            .padding(14)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(AppTheme.cardGradient)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(AppTheme.cyan.opacity(0.24), lineWidth: 1)
            )
            .shadow(color: AppTheme.cyan.opacity(0.12), radius: 14, y: 8)
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(DashboardStatButtonStyle())
    }
}

struct PillView: View {
    let text: String
    let tint: Color

    var body: some View {
        Text(text.uppercased())
            .font(.caption2.weight(.black))
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(tint.opacity(0.88))
            .clipShape(Capsule())
    }
}

struct DashboardView: View {
    @Binding var selectedTab: AppTab
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]
    @Query(sort: \TrainingProtocol.orderIndex) private var protocols: [TrainingProtocol]
    @Query(sort: \TrainingCompletion.completedAt, order: .reverse) private var trainingCompletions: [TrainingCompletion]
    @Query(sort: \CardioSession.completedAt, order: .reverse) private var cardioSessions: [CardioSession]
    @Query(sort: \DailyQuestCompletion.completedAt, order: .reverse) private var questCompletions: [DailyQuestCompletion]
    @Query(sort: \ActivityLog.createdAt, order: .reverse) private var logs: [ActivityLog]
    @State private var showCardioLog = false
    @State private var showPenalty = false
    @State private var showRestDay = false

    private var profile: UserProfile? { profiles.first }
    private var weeklyCardioCount: Int { min(ProgressionService.weeklyCardioSessions(from: cardioSessions).filter(\.countedTowardMandatoryWeeklyTarget).count, 2) }
    private var nextProtocol: TrainingProtocol? { protocols.first { $0.trainingNumber == (profile?.currentTrainingIndex ?? 1) } }
    private var todayQuestCount: Int { questCompletions.filter { Calendar.current.isDateInToday($0.completedAt) }.count }
    private var todayStrengthCount: Int { min(trainingCompletions.filter { Calendar.current.isDateInToday($0.completedAt) }.count, 1) }
    private var shouldOfferCardioNext: Bool {
        guard let lastStrength = trainingCompletions.first?.completedAt else { return false }
        guard let lastCardio = cardioSessions.first?.completedAt else { return true }
        return lastStrength > lastCardio
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    nextTrainingCard

                    if let profile {
                        HStack(spacing: 16) {
                            RankBadgeView(profile: profile)
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Hunter Profile").font(.caption.weight(.bold)).foregroundStyle(AppTheme.textSecondary)
                                Text("\(profile.rankCode)-Rank Hunter").font(.title3.weight(.black)).foregroundStyle(AppTheme.textPrimary)
                                XPProgressBar(currentXP: profile.currentXP, neededXP: ProgressionService.xpNeeded(for: profile.level))
                            }
                        }
                        .shadowFitCard()

                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                            NavigationLink {
                                RewardsView(wrapInNavigation: false)
                            } label: {
                                StatCardView(title: "Reward Tokens", value: "\(profile.rewardTokens)", icon: "hexagon.fill", tint: AppTheme.warning)
                            }
                            .buttonStyle(DashboardStatButtonStyle())
                            Button { showPenalty = true } label: {
                                StatCardView(title: "Penalty Debt", value: "\(profile.penaltyDebt)", icon: "exclamationmark.triangle.fill", tint: .red)
                            }
                            .buttonStyle(DashboardStatButtonStyle())
                            if let nextProtocol {
                                NavigationLink {
                                    TrainingDetailView(training: nextProtocol)
                                } label: {
                                    StatCardView(title: "Strength Today", value: "\(todayStrengthCount)/1", icon: "figure.strengthtraining.traditional", tint: todayStrengthCount == 1 ? .green : AppTheme.warning)
                                }
                                .buttonStyle(DashboardStatButtonStyle())
                            } else {
                                StatCardView(title: "Strength Today", value: "\(todayStrengthCount)/1", icon: "figure.strengthtraining.traditional", tint: todayStrengthCount == 1 ? .green : AppTheme.warning)
                            }
                            Button { showCardioLog = true } label: {
                                StatCardView(title: "Cardio This Week", value: "\(weeklyCardioCount)/2", icon: "heart.fill", tint: AppTheme.cyan)
                            }
                            .buttonStyle(DashboardStatButtonStyle())
                            Button { selectedTab = .quests } label: {
                                StatCardView(title: "Daily Quests", value: "\(todayQuestCount)", icon: "checklist", tint: AppTheme.blue)
                            }
                            .buttonStyle(DashboardStatButtonStyle())
                        }

                        RestDayDashboardButton { showRestDay = true }

                        recentLog
                    }
                }
                .padding()
            }
            .navigationTitle("Dashboard")
            .shadowFitBackground()
            .sheet(isPresented: $showCardioLog) { CardioLogView() }
            .sheet(isPresented: $showPenalty) { PenaltyReportView() }
            .sheet(isPresented: $showRestDay) { RestDayReportView() }
        }
    }

    private var nextTrainingCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Next Training").font(.headline.weight(.black)).foregroundStyle(AppTheme.textPrimary)
            if shouldOfferCardioNext {
                Text("Cardio Protocol")
                    .font(.title3.weight(.black))
                    .foregroundStyle(AppTheme.textPrimary)
                Text("Last session was strength. Complete a separate cardio session next in Training • Weekly cardio \(weeklyCardioCount)/2")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                PillView(text: "Training tab", tint: AppTheme.cyan)
            } else {
                Text(nextProtocol?.title ?? "Training 1")
                    .font(.title3.weight(.black))
                    .foregroundStyle(AppTheme.textPrimary)
                Text(nextProtocol.map { "Week \($0.weekNumber) • Training \($0.trainingNumber) • +\($0.baseXP) base XP" } ?? "Continue the strength cycle from Training 1.")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                PillView(text: "Strength", tint: AppTheme.warning)
            }
        }
        .shadowFitCard()
    }

    private var recentLog: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent System Log").font(.headline.weight(.black)).foregroundStyle(AppTheme.textPrimary)
            ForEach(logs.prefix(4)) { log in
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(log.title).font(.subheadline.weight(.bold)).foregroundStyle(AppTheme.textPrimary)
                        Text(log.details ?? log.type).font(.caption).foregroundStyle(AppTheme.textSecondary)
                    }
                    Spacer()
                    Text("\(log.xpDelta >= 0 ? "+" : "")\(log.xpDelta) XP")
                        .font(.caption.weight(.black))
                        .foregroundStyle(log.xpDelta >= 0 ? AppTheme.warning : .red)
                }
            }
        }
        .shadowFitCard()
    }

}

struct TrainingView: View {
    @Query(sort: \TrainingProtocol.orderIndex) private var protocols: [TrainingProtocol]
    @Query private var exercises: [TrainingExercise]
    @Query private var profiles: [UserProfile]
    @Query(sort: \TrainingCompletion.completedAt, order: .reverse) private var completions: [TrainingCompletion]
    @Query(sort: \CardioSession.completedAt, order: .reverse) private var cardioSessions: [CardioSession]
    @Query private var cardioProgress: [CardioProgress]
    @State private var showCardioLog = false

    private var profile: UserProfile? { profiles.first }
    private var weeklyCardioCount: Int { min(ProgressionService.weeklyCardioSessions(from: cardioSessions).filter(\.countedTowardMandatoryWeeklyTarget).count, 2) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    strengthSection
                    cardioSection
                }
                .padding()
            }
            .navigationTitle("Training Protocols")
            .shadowFitBackground()
            .sheet(isPresented: $showCardioLog) { CardioLogView() }
        }
    }

    private var strengthSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Strength Protocols").font(.title2.weight(.black)).foregroundStyle(AppTheme.textPrimary)
            ForEach([1, 2, 3, 4], id: \.self) { week in
                Text("Week \(week)").font(.headline.weight(.black)).foregroundStyle(AppTheme.cyan)
                ForEach(protocols.filter { $0.weekNumber == week }) { training in
                    let trainingStatus = status(for: training)
                    if canStart(training) {
                        NavigationLink {
                            TrainingDetailView(training: training)
                        } label: {
                            TrainingProtocolCard(training: training, exerciseCount: exercises.filter { $0.trainingProtocol?.id == training.id }.count, status: trainingStatus)
                        }
                        .buttonStyle(.plain)
                    } else {
                        TrainingProtocolCard(training: training, exerciseCount: exercises.filter { $0.trainingProtocol?.id == training.id }.count, status: trainingStatus)
                            .opacity(0.62)
                    }
                }
            }
        }
    }

    private var cardioSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Cardio Protocols").font(.title2.weight(.black)).foregroundStyle(AppTheme.textPrimary)
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Weekly Cardio Protocol").font(.headline.weight(.black)).foregroundStyle(AppTheme.textPrimary)
                        Text("Mandatory: 2 sessions/week • Max recommended: 3")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    Spacer()
                    PillView(text: "\(weeklyCardioCount)/2", tint: weeklyCardioCount >= 2 ? .green : AppTheme.warning)
                }
                Text("Rank \(cardioProgress.first?.rankCode ?? "E") • Best distance \(cardioProgress.first?.bestDistanceKm.map { String(format: "%.1f km", $0) } ?? "-")")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.textSecondary)
                PrimaryActionButton(title: "Log Cardio", systemImage: "heart.fill") { showCardioLog = true }
            }
            .shadowFitCard()
        }
    }

    private func status(for training: TrainingProtocol) -> String {
        if training.trainingNumber == profile?.currentTrainingIndex { return "recommended" }
        if completions.contains(where: { $0.trainingProtocol?.id == training.id }) { return "completed" }
        return "locked"
    }

    private func canStart(_ training: TrainingProtocol) -> Bool {
        training.trainingNumber == profile?.currentTrainingIndex
    }
}

struct TrainingProtocolCard: View {
    let training: TrainingProtocol
    let exerciseCount: Int
    let status: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(training.title).font(.headline.weight(.black)).foregroundStyle(AppTheme.textPrimary)
                    Text("Week \(training.weekNumber) • \(exerciseCount) exercises • +\(training.baseXP) base XP")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
                PillView(text: status, tint: status == "recommended" ? AppTheme.warning : status == "completed" ? .green : Color.gray)
            }
        }
        .shadowFitCard()
    }
}

struct ExerciseExecutionState {
    var completedSets = 0
    var extraSets = 0
    var actualWeight: Double?
    var actualReps: Int?
    var actualDurationSeconds: Int?
    var didIncreaseWeight = false
    var hasWeightProgression = false
    var isClosed = false
}

struct RestTimerContext: Identifiable {
    let id = UUID()
    let exerciseName: String
    let completedSetNumber: Int
}

struct WeightIncreaseContext: Identifiable {
    let id = UUID()
    let exercise: TrainingExercise
    let currentWeight: Double?
}

struct ExerciseGuide: Identifiable {
    let id: String
    let exerciseName: String
    let aliases: [String]
    let equipment: String
    let targetMuscles: String
    let howTo: [String]
    let commonMistakes: [String]
    let trainerNotes: String
    let source: String
}

struct ExerciseGuideContext: Identifiable {
    let id = UUID()
    let exercise: TrainingExercise
    let guide: ExerciseGuide
}

enum ExerciseGuideProvider {
    static func guide(for exercise: TrainingExercise) -> ExerciseGuide {
        guide(named: exercise.name) ?? fallbackGuide(for: exercise)
    }

    private static func guide(named name: String) -> ExerciseGuide? {
        let key = normalized(name)
        return guides.first { guide in
            normalized(guide.exerciseName) == key || guide.aliases.map { normalized($0) }.contains(key)
        }
    }

    private static func normalized(_ value: String) -> String {
        value
            .lowercased()
            .replacingOccurrences(of: "°", with: "")
            .replacingOccurrences(of: "-", with: " ")
            .replacingOccurrences(of: "/", with: " ")
            .replacingOccurrences(of: "dumbell", with: "dumbbell")
            .replacingOccurrences(of: "rises", with: "raises")
            .replacingOccurrences(of: "cossac", with: "cossack")
            .replacingOccurrences(of: "kopenhagen", with: "copenhagen")
            .split(separator: " ")
            .joined(separator: " ")
    }

    private static func fallbackGuide(for exercise: TrainingExercise) -> ExerciseGuide {
        ExerciseGuide(
            id: normalized(exercise.name),
            exerciseName: exercise.name,
            aliases: [],
            equipment: exercise.plannedWeightText == "bodyweight" ? "Bodyweight or available station from the plan." : "Use the equipment listed in the training plan.",
            targetMuscles: exercise.muscleGroupTags.isEmpty ? "Target muscles vary by movement." : exercise.muscleGroupTags,
            howTo: [
                "Set up with stable posture before starting.",
                "Move through a controlled range of motion.",
                "Match the planned reps, sets, and RPE for this protocol.",
                "Stop if the movement causes sharp pain."
            ],
            commonMistakes: [
                "Do not rush the reps.",
                "Do not lose posture to finish the set.",
                "Do not chase load if form breaks."
            ],
            trainerNotes: "Rest 1-2 minutes between sets. RPE means target effort after each set.",
            source: "Fallback guide"
        )
    }

    private static let guides: [ExerciseGuide] = [
        ExerciseGuide(id: "chest-press", exerciseName: "Chest press", aliases: ["Chest press on machine", "Chest press with dumbbells"], equipment: "Chest press machine or dumbbells with bench.", targetMuscles: "Chest, front shoulders, triceps.", howTo: ["Keep back supported and feet planted.", "Set shoulder blades stable before pressing.", "Press without aggressively locking the elbows.", "Return slowly until chest is stretched but shoulders stay controlled."], commonMistakes: ["Do not shrug shoulders.", "Do not bounce at the bottom.", "Do not flare elbows too aggressively.", "Do not use weight that breaks control."], trainerNotes: "Use the planned RPE target. Rest 1-2 minutes between sets.", source: "Training Plan PDF"),
        ExerciseGuide(id: "pec-fly", exerciseName: "Pec fly on butterfly machine", aliases: ["Pec fly on butterfly machine"], equipment: "Butterfly / pec fly machine.", targetMuscles: "Chest, especially inner chest control.", howTo: ["Sit tall with back against the pad.", "Keep elbows softly bent.", "Bring handles together under control.", "Return slowly without letting shoulders roll forward."], commonMistakes: ["Do not slam the machine stack.", "Do not over-stretch the shoulders.", "Do not turn it into a press.", "Keep wrists and elbows relaxed."], trainerNotes: "Controlled tempo matters more than load here.", source: "Training Plan PDF"),
        ExerciseGuide(id: "shoulder-press", exerciseName: "Shoulder press", aliases: ["Shoulder press"], equipment: "Dumbbells or shoulder press station.", targetMuscles: "Shoulders, triceps, upper chest support.", howTo: ["Brace torso before pressing.", "Start with weights near shoulder level.", "Press upward while ribs stay down.", "Lower under control to the start position."], commonMistakes: ["Do not over-arch the lower back.", "Do not shrug into the neck.", "Do not let wrists collapse.", "Avoid uncontrolled lockout."], trainerNotes: "Match the plan RPE and keep reps smooth.", source: "Training Plan PDF"),
        ExerciseGuide(id: "lateral-raises", exerciseName: "Lateral dumbbell raises", aliases: ["Lateral dumbell rises", "Lateral dumbbell raises"], equipment: "Pair of dumbbells.", targetMuscles: "Side delts.", howTo: ["Stand tall with slight elbow bend.", "Raise dumbbells out to the sides.", "Stop around shoulder height.", "Lower slowly and keep tension."], commonMistakes: ["Do not swing with the hips.", "Do not shrug shoulders.", "Do not turn thumbs sharply down.", "Use lighter weight if control breaks."], trainerNotes: "Small dumbbells are enough when form is strict.", source: "Training Plan PDF"),
        ExerciseGuide(id: "lat-pulldown", exerciseName: "Lat pulldown with wide grip", aliases: ["Lat pulldown with wide grip"], equipment: "Cable pulldown machine with wide grip handle.", targetMuscles: "Lats, upper back, biceps.", howTo: ["Sit locked under the pad.", "Grip wide and keep chest tall.", "Pull elbows down toward the ribs.", "Return slowly until arms are long."], commonMistakes: ["Do not pull behind the neck.", "Do not lean back excessively.", "Do not yank with momentum.", "Do not let shoulders rise uncontrolled."], trainerNotes: "Wide grip handle is listed in the plan equipment.", source: "Training Plan PDF"),
        ExerciseGuide(id: "cable-row", exerciseName: "Cable row with semi-wide handle", aliases: ["Cable row with semi-wide handle"], equipment: "Seated cable row with semi-wide handle.", targetMuscles: "Mid back, lats, rear delts, biceps.", howTo: ["Sit tall and brace.", "Start with arms long and shoulders controlled.", "Pull handle toward torso by driving elbows back.", "Return slowly without rounding hard."], commonMistakes: ["Do not rock the torso.", "Do not shrug.", "Do not turn it into a lower-back pull.", "Avoid half reps."], trainerNotes: "Semi-wide handle is listed in the PDF equipment.", source: "Training Plan PDF"),
        ExerciseGuide(id: "single-arm-row", exerciseName: "Single arm dumbbell row", aliases: ["Single arm dumbbell row"], equipment: "Dumbbell and bench/support.", targetMuscles: "Lats, mid back, rear delts, biceps.", howTo: ["Support the body with one hand.", "Keep spine neutral.", "Row dumbbell toward the hip.", "Lower with control and repeat each side."], commonMistakes: ["Do not twist aggressively.", "Do not shrug the shoulder.", "Do not pull only with the hand.", "Keep reps even on both sides."], trainerNotes: "Plan uses side-based sets; track both sides consistently.", source: "Training Plan PDF"),
        ExerciseGuide(id: "cable-forearm-extension", exerciseName: "Cable forearm extension", aliases: ["Cable forearm extension"], equipment: "Cable station with rope/bar handle.", targetMuscles: "Triceps.", howTo: ["Stand close to the cable.", "Pin elbows near your sides.", "Extend forearms down until triceps contract.", "Return slowly without moving elbows forward."], commonMistakes: ["Do not swing the torso.", "Do not let elbows drift.", "Do not rush the return.", "Avoid wrist collapse."], trainerNotes: "This is tracked as cable arm extension in the plan.", source: "Training Plan PDF"),
        ExerciseGuide(id: "ez-curl", exerciseName: "Forearm flexion with EZ-bar", aliases: ["Forearm flexion with EZ-bar"], equipment: "EZ-bar.", targetMuscles: "Biceps and forearm flexors.", howTo: ["Stand tall holding the EZ-bar.", "Keep elbows close to the body.", "Curl up without swinging.", "Lower slowly to full control."], commonMistakes: ["Do not lean back to lift.", "Do not let elbows travel far forward.", "Do not bounce out of the bottom.", "Use a load that keeps wrists comfortable."], trainerNotes: "EZ-bar is listed in the plan equipment.", source: "Training Plan PDF"),
        ExerciseGuide(id: "back-squat", exerciseName: "Back squat", aliases: ["Back squat"], equipment: "Barbell and squat rack.", targetMuscles: "Quads, glutes, hamstrings, core.", howTo: ["Set the bar securely on upper back.", "Brace before descending.", "Squat with knees tracking over feet.", "Drive up while keeping torso controlled."], commonMistakes: ["Do not collapse knees inward.", "Do not lose brace.", "Do not bounce uncontrolled.", "Avoid depth that causes pain or form loss."], trainerNotes: "Use controlled form and planned RPE.", source: "Training Plan PDF"),
        ExerciseGuide(id: "split-squat", exerciseName: "Split squat with dumbbells", aliases: ["Split squat with dumbbells", "Bulgarian split squat"], equipment: "Dumbbells; bench if Bulgarian variation.", targetMuscles: "Quads, glutes, hamstrings, adductors.", howTo: ["Set a stable split stance.", "Lower straight down under control.", "Keep front foot planted.", "Drive through the front leg and repeat each side."], commonMistakes: ["Do not wobble through reps.", "Do not let front knee cave inward.", "Do not push mostly from the back leg.", "Avoid rushing side changes."], trainerNotes: "Plan uses side-based sets; complete both sides.", source: "Training Plan PDF"),
        ExerciseGuide(id: "rdl", exerciseName: "Romanian deadlift", aliases: ["RDL", "Romanian deadlift"], equipment: "Barbell or dumbbells.", targetMuscles: "Hamstrings, glutes, back extensors.", howTo: ["Stand tall and brace.", "Hinge hips back with soft knees.", "Lower until hamstrings are stretched.", "Drive hips forward to stand tall."], commonMistakes: ["Do not round the back.", "Do not squat the movement.", "Do not let the weight drift far away.", "Stop before form breaks."], trainerNotes: "Use controlled tempo and keep RPE target honest.", source: "Training Plan PDF"),
        ExerciseGuide(id: "hip-thrust", exerciseName: "Hip thrust", aliases: ["Hip thrust"], equipment: "Bench and barbell/machine.", targetMuscles: "Glutes, hamstrings.", howTo: ["Set upper back against bench.", "Keep feet planted.", "Drive hips upward until glutes contract.", "Lower under control without overextending the back."], commonMistakes: ["Do not over-arch at the top.", "Do not push through toes only.", "Do not let knees collapse.", "Keep chin and ribs controlled."], trainerNotes: "Progress load only when lockout stays controlled.", source: "Training Plan PDF"),
        ExerciseGuide(id: "cossack", exerciseName: "Cossack squat with TRX", aliases: ["Cossack squat with TRX", "Cossac squat with TRX"], equipment: "TRX or stable suspension handle.", targetMuscles: "Adductors, quads, glutes, hip mobility.", howTo: ["Hold TRX lightly for balance.", "Shift weight to one side.", "Sit into the working leg while the other leg lengthens.", "Return with control and alternate sides."], commonMistakes: ["Do not drop uncontrolled.", "Do not force painful depth.", "Do not pull hard with arms.", "Keep heel contact where possible."], trainerNotes: "TRX is listed in the plan equipment.", source: "Training Plan PDF"),
        ExerciseGuide(id: "reverse-nordic", exerciseName: "Reverse nordic curl", aliases: ["Reverse nordic curl"], equipment: "Mat; optional plate from plan.", targetMuscles: "Quads and hip flexor control.", howTo: ["Kneel tall and brace glutes.", "Lean back slowly from the knees.", "Keep hips extended.", "Return using quads under control."], commonMistakes: ["Do not bend at hips.", "Do not drop backward.", "Do not force range.", "Avoid knee pain."], trainerNotes: "Some plan sessions add a 5 kg plate.", source: "Training Plan PDF"),
        ExerciseGuide(id: "copenhagen", exerciseName: "Copenhagen adduction", aliases: ["Copenhagen adduction", "Kopenhagen adduction"], equipment: "Bench or stable support.", targetMuscles: "Adductors, obliques, core.", howTo: ["Set top leg on support.", "Lift hips into a side plank.", "Keep body in a straight line.", "Lower with control and repeat each side."], commonMistakes: ["Do not twist hips open.", "Do not let shoulder collapse.", "Do not rush reps.", "Scale range if adductors cramp."], trainerNotes: "Plan uses side-based work; complete both sides.", source: "Training Plan PDF"),
        ExerciseGuide(id: "side-bends", exerciseName: "Side bends with kettlebell", aliases: ["Side bends with kettlebell"], equipment: "Kettlebell.", targetMuscles: "Obliques and lateral core.", howTo: ["Stand tall holding the kettlebell.", "Bend sideways slowly.", "Use obliques to return upright.", "Keep movement small and controlled."], commonMistakes: ["Do not rotate the torso.", "Do not rush side to side.", "Do not use excessive weight.", "Keep shoulders stacked."], trainerNotes: "Plan uses side-based sets.", source: "Training Plan PDF"),
        ExerciseGuide(id: "leg-curl", exerciseName: "Leg flexion on machine", aliases: ["Leg flexion on machine"], equipment: "Seated or lying leg curl machine.", targetMuscles: "Hamstrings.", howTo: ["Set machine pads comfortably.", "Keep hips stable against the pad.", "Curl through a controlled range.", "Return slowly without dropping the stack."], commonMistakes: ["Do not lift hips.", "Do not slam the weight.", "Do not shorten every rep.", "Avoid knee discomfort."], trainerNotes: "Machine variation depends on gym equipment.", source: "General Reference"),
        ExerciseGuide(id: "leg-extension", exerciseName: "Leg extension", aliases: ["Leg extension"], equipment: "Leg extension machine.", targetMuscles: "Quads.", howTo: ["Set pad near lower shin.", "Sit back against the pad.", "Extend knees until quads contract.", "Lower slowly."], commonMistakes: ["Do not swing the weight.", "Do not lock painfully.", "Do not lift hips.", "Use controlled range."], trainerNotes: "Good for quad isolation after main lifts.", source: "General Reference"),
        ExerciseGuide(id: "leg-adduction", exerciseName: "Leg adduction", aliases: ["Leg adduction"], equipment: "Adduction machine.", targetMuscles: "Inner thighs/adductors.", howTo: ["Sit tall on the machine.", "Start from a comfortable open position.", "Bring legs together under control.", "Return slowly."], commonMistakes: ["Do not force painful stretch.", "Do not slam pads together.", "Do not lean excessively.", "Keep pelvis stable."], trainerNotes: "Use strict control over load.", source: "General Reference"),
        ExerciseGuide(id: "leg-abduction", exerciseName: "Leg abduction", aliases: ["Leg abduction"], equipment: "Abduction machine.", targetMuscles: "Glute medius, outer hips.", howTo: ["Sit tall and brace.", "Push legs outward under control.", "Pause briefly at the outside.", "Return slowly."], commonMistakes: ["Do not rock torso.", "Do not bounce.", "Do not chase excessive range.", "Keep reps smooth."], trainerNotes: "Useful for hip stability work.", source: "General Reference"),
        ExerciseGuide(id: "calf-raises", exerciseName: "Standing calf raises", aliases: ["Standing calf raises"], equipment: "Dumbbells or calf raise station.", targetMuscles: "Calves.", howTo: ["Stand tall with stable support if needed.", "Rise onto toes under control.", "Pause briefly at the top.", "Lower slowly to a stretch."], commonMistakes: ["Do not bounce.", "Do not roll ankles outward.", "Do not cut the range short.", "Keep knees controlled."], trainerNotes: "Plan uses dumbbells in each hand.", source: "General Reference"),
        ExerciseGuide(id: "leg-press", exerciseName: "45 Leg Press", aliases: ["45° Leg Press", "45 Leg Press"], equipment: "45-degree leg press machine.", targetMuscles: "Quads, glutes, hamstrings.", howTo: ["Set feet firmly on platform.", "Lower sled under control.", "Keep knees tracking with toes.", "Press without locking knees aggressively."], commonMistakes: ["Do not let hips lift.", "Do not collapse knees inward.", "Do not go deeper than control allows.", "Do not slam the stops."], trainerNotes: "Plan may start with empty platform or light load.", source: "General Reference"),
        ExerciseGuide(id: "core", exerciseName: "Core floor work", aliases: ["Russian twist", "Half-crunches", "Plank"], equipment: "Mat; optional plate for twists/crunches.", targetMuscles: "Abs, obliques, deep core.", howTo: ["Brace before each rep or hold.", "Move slowly and keep breathing.", "Keep spine controlled.", "Stop before form collapses."], commonMistakes: ["Do not yank the neck.", "Do not rush rotations.", "Do not sag in plank.", "Avoid pain in lower back."], trainerNotes: "Plan uses timed core work and controlled RPE.", source: "General Reference")
    ]
}

struct ExerciseExecutionCardView: View {
    let exercise: TrainingExercise
    let progress: ExerciseProgress?
    let state: ExerciseExecutionState
    let isSelected: Bool
    let onSelect: () -> Void
    let onCompleteSet: () -> Void
    let onAddExtraSet: () -> Void
    let onIncrease: () -> Void
    let onClose: () -> Void
    let onShowGuide: () -> Void
    let guide: ExerciseGuide?
    let isAnyGuideExpanded: Bool
    let isGuideExpanded: Bool
    let onCloseGuide: () -> Void
    @State private var dragOffset: CGFloat = 0
    @State private var isCloseRevealed = false

    private let swipeActionWidth: CGFloat = 104
    private let swipeActionSpacing: CGFloat = 8
    private let swipeActionGap: CGFloat = 10
    private var canRevealActions: Bool { !state.isClosed }
    private var isInteractionSuppressed: Bool { isAnyGuideExpanded && !isGuideExpanded }
    private var closeRevealDistance: CGFloat {
        actionTrayWidth + swipeActionGap
    }
    private var actionTrayWidth: CGFloat {
        let actionCount: CGFloat = canCloseForToday ? 2 : 1
        return (swipeActionWidth * actionCount) + (swipeActionSpacing * max(actionCount - 1, 0))
    }

    private var actionTitle: String {
        switch exercise.progressionType {
        case "duration": "Increase Duration"
        case "bodyweight": "Add Reps"
        default: "Increase Weight"
        }
    }

    private var canCloseForToday: Bool {
        !state.isClosed && state.completedSets >= exercise.plannedSets
    }

    var body: some View {
        ZStack(alignment: .trailing) {
            if canRevealActions && !isInteractionSuppressed {
                HStack(spacing: swipeActionSpacing) {
                    swipeActionButton(title: actionTitle, icon: "arrow.up.forward", tint: AppTheme.warning) {
                        resetSwipeReveal()
                        onIncrease()
                    }
                    if canCloseForToday {
                        swipeActionButton(title: "Close\nToday", icon: "lock.fill", tint: AppTheme.cyan) {
                            resetSwipeReveal()
                            onClose()
                        }
                    }
                }
                .frame(width: actionTrayWidth)
                .padding(.vertical, 6)
            }

            cardContent
                .contentShape(Rectangle())
                .onTapGesture {
                    if isInteractionSuppressed {
                        onCloseGuide()
                    } else if isCloseRevealed {
                        withAnimation(.easeOut(duration: 0.12)) {
                            isCloseRevealed = false
                            dragOffset = 0
                        }
                    } else {
                        onSelect()
                    }
                }
                .allowsHitTesting(!state.isClosed)
                .offset(x: cardOffset)
                .simultaneousGesture(closeRevealGesture)
                .simultaneousGesture(LongPressGesture(minimumDuration: 0.25).onEnded { _ in
                    if !isInteractionSuppressed {
                        onShowGuide()
                    }
                })
                .animation(.easeOut(duration: 0.12), value: dragOffset)
        }
        .clipped()
        .onChange(of: canRevealActions) { _, newValue in
            if !newValue {
                isCloseRevealed = false
                dragOffset = 0
            }
        }
    }

    private var cardContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(exercise.name)
                        .font(.headline.weight(.black))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(planLine)
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 5) {
                    PillView(text: progress?.rankCode ?? "E", tint: state.hasWeightProgression ? AppTheme.warning : AppTheme.blue)
                    Text("\(state.completedSets + state.extraSets)/\(exercise.plannedSets)")
                        .font(.caption.weight(.black))
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }

            if let suggestion = progress?.suggestedNextWeightText {
                SuggestedWeightRow(text: "System suggestion: \(suggestion)")
            }

            ExerciseProgressBar(plannedSets: exercise.plannedSets, completedSets: state.completedSets, extraSets: state.extraSets)

            if state.isClosed {
                Text("Closed for today")
                    .font(.caption.weight(.black))
                    .foregroundStyle(AppTheme.textSecondary)
            } else if isSelected {
                if !exercise.notes.isEmpty {
                    Text(exercise.notes)
                        .font(.caption)
                        .foregroundStyle(AppTheme.warning)
                }
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(state.completedSets >= exercise.plannedSets ? "Add extra set" : "Complete set")
                            .font(.caption.weight(.black))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text(state.completedSets >= exercise.plannedSets ? "Extra XP counts first 3" : "Logs one completed planned set")
                            .font(.caption2)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    Spacer()
                    Button(action: state.completedSets >= exercise.plannedSets ? onAddExtraSet : onCompleteSet) {
                        Image(systemName: "plus")
                            .font(.headline.weight(.black))
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                            .background(
                                Circle().fill(state.completedSets >= exercise.plannedSets ? AnyShapeStyle(AppTheme.warning) : AnyShapeStyle(AppTheme.glowGradient))
                            )
                            .shadow(color: (state.completedSets >= exercise.plannedSets ? AppTheme.warning : AppTheme.cyan).opacity(0.32), radius: 12)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                }
            }

            if isGuideExpanded, let guide {
                exerciseGuideContent(guide)
                    .transition(
                        .asymmetric(
                            insertion: .move(edge: .top).combined(with: .opacity),
                            removal: .opacity
                        )
                    )
            }

        }
        .shadowFitCard()
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(isGuideExpanded ? AppTheme.cyan.opacity(0.95) : (isSelected ? AppTheme.cyan.opacity(0.75) : .clear), lineWidth: isGuideExpanded ? 2 : 1.5)
        )
        .shadow(color: isGuideExpanded ? AppTheme.cyan.opacity(0.34) : completionGlow, radius: isGuideExpanded ? 24 : (state.completedSets >= exercise.plannedSets ? 12 : 0), y: isGuideExpanded ? 10 : 0)
        .opacity(state.isClosed ? 0.48 : 1)
        .animation(.spring(response: 0.30, dampingFraction: 0.88), value: isGuideExpanded)
    }

    private var cardOffset: CGFloat {
        if state.isClosed { return 0 }
        return dragOffset
    }

    private var closeRevealGesture: some Gesture {
        DragGesture(minimumDistance: 18)
            .onChanged { value in
                guard canRevealActions && !isInteractionSuppressed else { return }
                let horizontal = value.translation.width
                let vertical = abs(value.translation.height)
                guard abs(horizontal) > vertical else { return }
                let baseOffset = isCloseRevealed ? -closeRevealDistance : 0
                dragOffset = min(max(baseOffset + horizontal, -closeRevealDistance), 0)
            }
            .onEnded { value in
                guard canRevealActions && !isInteractionSuppressed else { return }
                let projectedOffset = (isCloseRevealed ? -closeRevealDistance : 0) + value.translation.width
                isCloseRevealed = projectedOffset < -56
                withAnimation(.easeOut(duration: 0.12)) {
                    dragOffset = isCloseRevealed ? -closeRevealDistance : 0
                }
            }
    }

    private func resetSwipeReveal() {
        withAnimation(.easeOut(duration: 0.12)) {
            isCloseRevealed = false
            dragOffset = 0
        }
    }

    private func swipeActionButton(title: String, icon: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.title3.weight(.black))
                    .foregroundStyle(tint)
                Text(title)
                    .font(.caption2.weight(.black))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }
            .foregroundStyle(AppTheme.textPrimary)
            .frame(width: swipeActionWidth)
            .frame(maxHeight: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [AppTheme.elevatedSurface.opacity(0.98), tint.opacity(0.18)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(tint.opacity(0.55), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .shadow(color: tint.opacity(0.22), radius: 12, y: 6)
            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var planLine: String {
        let target = exercise.plannedDurationSeconds.map { "\($0)s" } ?? exercise.plannedRepsText
        return "Planned: \(exercise.plannedWeightText) • \(target) • \(exercise.plannedSets) sets • RPE \(exercise.plannedRPE)"
    }

    private func exerciseGuideContent(_ guide: ExerciseGuide) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Exercise Intel", systemImage: "info.circle.fill")
                    .font(.caption.weight(.black))
                    .foregroundStyle(AppTheme.cyan)
                Spacer()
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                guideInfoBlock(title: "Equipment", icon: "figure.strengthtraining.traditional", tint: AppTheme.cyan, text: guide.equipment)
                guideInfoBlock(title: "Muscles", icon: "scope", tint: AppTheme.purple, text: guide.targetMuscles)
            }

            guideSection(title: "How To", icon: "list.bullet", tint: AppTheme.blue, lines: guide.howTo)
            guideSection(title: "Avoid", icon: "exclamationmark.triangle.fill", tint: AppTheme.warning, lines: guide.commonMistakes)
            guideSection(title: "Trainer Note", icon: "info.circle", tint: .green, lines: [guide.trainerNotes])
        }
        .padding(.top, 2)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(AppTheme.surface.opacity(0.78))
                .overlay(AppTheme.glowGradient.opacity(0.08))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(AppTheme.cyan.opacity(0.22), lineWidth: 1)
        )
    }

    private func guideInfoBlock(title: String, icon: String, tint: Color, text: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(title, systemImage: icon)
                .font(.caption.weight(.black))
                .foregroundStyle(tint)
            Text(text)
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 9)
        .padding(.vertical, 7)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func guideSection(title: String, icon: String, tint: Color, lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(title, systemImage: icon)
                .font(.caption.weight(.black))
                .foregroundStyle(tint)
            VStack(alignment: .leading, spacing: 2) {
                ForEach(lines.filter { !$0.isEmpty }, id: \.self) { line in
                    HStack(alignment: .top, spacing: 8) {
                        Circle()
                            .fill(tint.opacity(0.9))
                            .frame(width: 4, height: 4)
                            .padding(.top, 5)
                        Text(line)
                            .font(.caption2)
                            .foregroundStyle(AppTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    private var completionGlow: Color {
        state.hasWeightProgression ? AppTheme.warning.opacity(0.28) : AppTheme.cyan.opacity(0.18)
    }
}

struct ExerciseProgressBar: View {
    let plannedSets: Int
    let completedSets: Int
    let extraSets: Int

    private var plannedProgress: Double {
        guard plannedSets > 0 else { return 0 }
        return min(Double(completedSets) / Double(plannedSets), 1)
    }

    private var extraProgress: Double {
        min(Double(extraSets) / 3, 1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            GeometryReader { proxy in
                let plannedWidth = proxy.size.width * 0.76
                let extraWidth = proxy.size.width * 0.24
                HStack(spacing: 0) {
                    ZStack(alignment: .leading) {
                        Rectangle().fill(Color.white.opacity(0.10))
                        Rectangle().fill(AppTheme.glowGradient).frame(width: plannedWidth * plannedProgress)
                    }
                    ZStack(alignment: .leading) {
                        Rectangle().fill(Color.white.opacity(extraSets > 0 ? 0.10 : 0.04))
                        Rectangle().fill(AppTheme.warning).frame(width: extraWidth * extraProgress)
                    }
                }
                .clipShape(Capsule())
            }
            .frame(height: 10)

            if extraSets > 0 {
                Text("Extra sets: \(extraSets) logged • XP counts first 3")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.warning)
            }
        }
    }
}

struct SuggestedWeightRow: View {
    let text: String

    var body: some View {
        Label(text, systemImage: "sparkles")
            .font(.caption.weight(.bold))
            .foregroundStyle(AppTheme.warning)
            .padding(.vertical, 6)
            .padding(.horizontal, 8)
            .background(AppTheme.warning.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

struct WeightIncreaseSheet: View {
    @Environment(\.dismiss) private var dismiss
    let exercise: TrainingExercise
    let currentWeight: Double?
    let onSave: (Double) -> Void
    @State private var weightText = ""

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(alignment: .top, spacing: 12) {
                                Image(systemName: "arrow.up.forward")
                                    .font(.title3.weight(.black))
                                    .foregroundStyle(.white)
                                    .frame(width: 44, height: 44)
                                    .background(AppTheme.warning.opacity(0.9))
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                VStack(alignment: .leading, spacing: 5) {
                                    Text("[System] Progression Input")
                                        .font(.caption.weight(.black))
                                        .foregroundStyle(AppTheme.warning)
                                    Text(exercise.name)
                                        .font(.title3.weight(.black))
                                        .foregroundStyle(AppTheme.textPrimary)
                                    Text("Current: \(currentWeight.map { ProgressionService.formatWeight($0) } ?? exercise.plannedWeightText) kg")
                                        .font(.caption)
                                        .foregroundStyle(AppTheme.textSecondary)
                                }
                            }

                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("New weight")
                                        .font(.caption.weight(.black))
                                        .foregroundStyle(AppTheme.textSecondary)
                                    TextField("0", text: $weightText)
                                        .keyboardType(.decimalPad)
                                        .font(.title.weight(.black))
                                        .textFieldStyle(.plain)
                                        .foregroundStyle(AppTheme.textPrimary)
                                }
                                Text("kg")
                                    .font(.headline.weight(.black))
                                    .foregroundStyle(AppTheme.warning)
                            }
                            .padding(12)
                            .background(AppTheme.surface.opacity(0.82))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                        .floatingSystemCard(tint: AppTheme.warning)

                        Label("Large increases should stay controlled. This is tracking feedback, not medical advice.", systemImage: "exclamationmark.triangle.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.warning)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(AppTheme.surface.opacity(0.72))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                        PrimaryActionButton(title: "Save Weight", systemImage: "checkmark") {
                            if let value = Double(weightText.replacingOccurrences(of: ",", with: ".")) {
                                onSave(value)
                            }
                            dismiss()
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("Increase Weight")
            .navigationBarTitleDisplayMode(.inline)
            .shadowFitBackground()
            .onAppear {
                weightText = currentWeight.map { ProgressionService.formatWeight($0) } ?? ""
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
        }
    }
}

struct ExerciseGuideFloatingPanel: View {
    let context: ExerciseGuideContext
    let guideNamespace: Namespace.ID
    let onClose: () -> Void

    private var exercise: TrainingExercise { context.exercise }
    private var guide: ExerciseGuide { context.guide }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "figure.strengthtraining.traditional")
                    .font(.title3.weight(.black))
                    .foregroundStyle(.white)
                    .frame(width: 38, height: 38)
                    .background(AppTheme.glowGradient)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text("Expanded Exercise")
                        .font(.caption.weight(.black))
                        .foregroundStyle(AppTheme.cyan)
                    Text(exercise.name)
                        .font(.headline.weight(.black))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("Planned: \(exercise.plannedWeightText) • \(exercise.plannedDurationSeconds.map { "\($0)s" } ?? exercise.plannedRepsText) • \(exercise.plannedSets) sets • RPE \(exercise.plannedRPE)")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Spacer()

                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.caption.weight(.black))
                        .foregroundStyle(AppTheme.textSecondary)
                        .frame(width: 30, height: 30)
                        .background(Color.white.opacity(0.08))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }

            Rectangle()
                .fill(AppTheme.glowGradient.opacity(0.45))
                .frame(height: 1)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                compactGuideBlock(title: "Equipment", icon: "figure.strengthtraining.traditional", tint: AppTheme.cyan, text: guide.equipment)
                compactGuideBlock(title: "Muscles", icon: "scope", tint: AppTheme.purple, text: guide.targetMuscles)
            }

            guideSection(title: "How To", icon: "list.bullet", tint: AppTheme.blue, lines: guide.howTo)
            guideSection(title: "Avoid", icon: "exclamationmark.triangle.fill", tint: AppTheme.warning, lines: guide.commonMistakes)
            guideSection(title: "Trainer Note", icon: "info.circle", tint: .green, lines: [guide.trainerNotes])
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
        .frame(maxWidth: 560)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(AppTheme.elevatedSurface.opacity(0.98))
                .overlay(AppTheme.glowGradient.opacity(0.10))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(AppTheme.cyan.opacity(0.38), lineWidth: 1)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
                .padding(1)
        )
        .shadow(color: AppTheme.cyan.opacity(0.26), radius: 22, y: 10)
        .shadow(color: Color.black.opacity(0.42), radius: 22, y: 12)
        .matchedGeometryEffect(id: guideMatchID, in: guideNamespace, isSource: false)
    }

    private func compactGuideBlock(title: String, icon: String, tint: Color, text: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(title, systemImage: icon)
                .font(.caption.weight(.black))
                .foregroundStyle(tint)
            Text(text)
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func guideSection(title: String, icon: String, tint: Color, lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(title, systemImage: icon)
                .font(.caption.weight(.black))
                .foregroundStyle(tint)
            VStack(alignment: .leading, spacing: 2) {
                ForEach(lines.filter { !$0.isEmpty }, id: \.self) { line in
                    HStack(alignment: .top, spacing: 8) {
                        Circle()
                            .fill(tint.opacity(0.9))
                            .frame(width: 4, height: 4)
                            .padding(.top, 5)
                        Text(line)
                            .font(.caption2)
                            .foregroundStyle(AppTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    private var guideMatchID: String {
        "exercise-guide-\(exercise.id.uuidString)"
    }
}

struct RestTimerView: View {
    let context: RestTimerContext
    let onFinish: () -> Void
    @State private var remainingSeconds = 120

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()
            VStack(spacing: 22) {
                Text(context.exerciseName)
                    .font(.title2.weight(.black))
                    .foregroundStyle(AppTheme.textPrimary)
                Text("Set \(context.completedSetNumber) complete")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(AppTheme.cyan)
                ZStack {
                    Circle().stroke(Color.white.opacity(0.10), lineWidth: 14)
                    Circle()
                        .trim(from: 0, to: CGFloat(Double(remainingSeconds) / 120))
                        .stroke(AppTheme.glowGradient, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text(timeText)
                        .font(.system(size: 56, weight: .black, design: .rounded))
                        .foregroundStyle(AppTheme.textPrimary)
                }
                .frame(width: 220, height: 220)
                Text("Rest 1-2 min between sets")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
                PrimaryActionButton(title: "Skip Rest", systemImage: "forward.fill", action: onFinish)
                    .padding(.horizontal)
            }
            .padding()
        }
        .task {
            while remainingSeconds > 0 {
                try? await Task.sleep(for: .seconds(1))
                if !Task.isCancelled {
                    remainingSeconds -= 1
                }
            }
            if !Task.isCancelled {
                onFinish()
            }
        }
    }

    private var timeText: String {
        String(format: "%02d:%02d", remainingSeconds / 60, remainingSeconds % 60)
    }
}

struct TrainingDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]
    @Query(sort: \TrainingExercise.orderIndex) private var allExercises: [TrainingExercise]
    @Query private var progressRecords: [ExerciseProgress]
    let training: TrainingProtocol
    @State private var selectedExerciseID: UUID?
    @State private var states: [UUID: ExerciseExecutionState] = [:]
    @State private var restTimerContext: RestTimerContext?
    @State private var weightIncreaseContext: WeightIncreaseContext?
    @State private var systemMessage = ""
    @State private var showSystemMessage = false
    @State private var result: ProtocolCompletionResult?
    @State private var guideContext: ExerciseGuideContext?

    private var exercises: [TrainingExercise] { allExercises.filter { $0.trainingProtocol?.id == training.id }.sorted { $0.orderIndex < $1.orderIndex } }
    private var isRecommendedProtocol: Bool { training.trainingNumber == profiles.first?.currentTrainingIndex }

    var body: some View {
        ZStack {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(training.title).font(.largeTitle.weight(.black)).foregroundStyle(AppTheme.textPrimary)
                    Text("Rest 1-2 min between sets. RPE is target effort after each set.")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                    Text("Base XP: \(training.baseXP) • Perfect completion: +25 XP and +1 token")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(AppTheme.warning)
                }
                .shadowFitCard()
                .blur(radius: guideContext == nil ? 0 : 4)
                .opacity(guideContext == nil ? 1 : 0.42)
                .contentShape(Rectangle())
                .onTapGesture {
                    if guideContext != nil {
                        closeGuide()
                    }
                }

                if isRecommendedProtocol {
                    ForEach(exercises) { exercise in
                        let isExpandedGuide = guideContext?.exercise.id == exercise.id
                        ExerciseExecutionCardView(
                            exercise: exercise,
                            progress: progress(for: exercise),
                            state: states[exercise.id] ?? initialState(for: exercise),
                            isSelected: selectedExerciseID == exercise.id,
                            onSelect: { selectedExerciseID = exercise.id },
                            onCompleteSet: { completeSet(for: exercise, isExtra: false) },
                            onAddExtraSet: { completeSet(for: exercise, isExtra: true) },
                            onIncrease: { weightIncreaseContext = WeightIncreaseContext(exercise: exercise, currentWeight: states[exercise.id]?.actualWeight ?? exercise.plannedWeightValue) },
                            onClose: { closeExercise(exercise) },
                            onShowGuide: {
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                                    selectedExerciseID = exercise.id
                                    let feedback = UIImpactFeedbackGenerator(style: .heavy)
                                    feedback.prepare()
                                    feedback.impactOccurred(intensity: 1.0)
                                    guideContext = ExerciseGuideContext(exercise: exercise, guide: ExerciseGuideProvider.guide(for: exercise))
                                }
                            },
                            guide: isExpandedGuide ? guideContext?.guide : nil,
                            isAnyGuideExpanded: guideContext != nil,
                            isGuideExpanded: isExpandedGuide,
                            onCloseGuide: {
                                closeGuide()
                            }
                        )
                        .blur(radius: guideContext != nil && !isExpandedGuide ? 4 : 0)
                        .opacity(guideContext != nil && !isExpandedGuide ? 0.38 : 1)
                        .zIndex(isExpandedGuide ? 40 : 0)
                    }

                    PrimaryActionButton(title: "Complete Protocol", systemImage: "checkmark.seal.fill") { completeProtocol() }
                        .blur(radius: guideContext == nil ? 0 : 4)
                        .opacity(guideContext == nil ? 1 : 0.38)
                        .disabled(guideContext != nil)
                } else {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("[System] Protocol Locked")
                            .font(.headline.weight(.black))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("Complete Training \(profiles.first?.currentTrainingIndex ?? 1) next. Previous or future protocols can be reviewed, but cannot be started out of order.")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    .shadowFitCard()

                    ForEach(exercises) { exercise in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(exercise.name)
                                .font(.headline.weight(.black))
                                .foregroundStyle(AppTheme.textPrimary)
                            Text("Planned: \(exercise.plannedWeightText) • \(exercise.plannedDurationSeconds.map { "\($0)s" } ?? exercise.plannedRepsText) • \(exercise.plannedSets) sets • RPE \(exercise.plannedRPE)")
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                        .shadowFitCard()
                        .opacity(0.62)
                    }
                }
            }
            .padding()
        }
        .background {
            if guideContext != nil {
                Color.black.opacity(0.28)
                    .ignoresSafeArea()
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.16), value: guideContext?.id)

            if showSystemMessage {
                Color.black.opacity(0.52)
                    .ignoresSafeArea()
                    .onTapGesture { showSystemMessage = false }
                    .transition(.opacity)
                SystemNoticeOverlay(title: "[System] Training Notice", message: systemMessage, icon: "sparkles", tint: AppTheme.warning, actionTitle: "OK") {
                    showSystemMessage = false
                }
                .padding(.horizontal, 18)
                .transition(.scale(scale: 0.96).combined(with: .opacity))
                .zIndex(60)
            }
        }
        .navigationTitle("Protocol Detail")
        .navigationBarTitleDisplayMode(.inline)
        .shadowFitBackground()
        .onAppear { initializeDrafts() }
        .fullScreenCover(item: $restTimerContext) { context in
            RestTimerView(context: context) { restTimerContext = nil }
        }
        .sheet(item: $weightIncreaseContext) { context in
            WeightIncreaseSheet(exercise: context.exercise, currentWeight: context.currentWeight) { newWeight in
                increaseWeight(for: context.exercise, to: newWeight)
            }
        }
        .sheet(item: $result) { report in
            ProtocolCompletionReportView(result: report) {
                result = nil
                dismiss()
            }
        }
    }

    private func initializeDrafts() {
        for exercise in exercises where states[exercise.id] == nil {
            states[exercise.id] = initialState(for: exercise)
        }
        selectedExerciseID = selectedExerciseID ?? exercises.first?.id
    }

    private func closeGuide() {
        withAnimation(.spring(response: 0.24, dampingFraction: 0.9)) {
            guideContext = nil
        }
    }

    private func initialState(for exercise: TrainingExercise) -> ExerciseExecutionState {
        ExerciseExecutionState(actualWeight: exercise.plannedWeightValue, actualReps: exercise.plannedRepsMax ?? exercise.plannedRepsMin, actualDurationSeconds: exercise.plannedDurationSeconds)
    }

    private func progress(for exercise: TrainingExercise) -> ExerciseProgress? {
        progressRecords.first { $0.exerciseName == exercise.name }
    }

    private func completeSet(for exercise: TrainingExercise, isExtra: Bool) {
        var state = states[exercise.id] ?? initialState(for: exercise)
        guard !state.isClosed else { return }
        if isExtra || state.completedSets >= exercise.plannedSets {
            state.extraSets += 1
        } else {
            state.completedSets += 1
        }
        states[exercise.id] = state
        selectedExerciseID = exercise.id
        restTimerContext = RestTimerContext(exerciseName: exercise.name, completedSetNumber: state.completedSets + state.extraSets)
    }

    private func closeExercise(_ exercise: TrainingExercise) {
        var state = states[exercise.id] ?? initialState(for: exercise)
        guard state.completedSets >= exercise.plannedSets else { return }
        state.isClosed = true
        states[exercise.id] = state
        if selectedExerciseID == exercise.id {
            selectedExerciseID = nil
        }
    }

    private func increaseWeight(for exercise: TrainingExercise, to newWeight: Double) {
        var state = states[exercise.id] ?? initialState(for: exercise)
        let oldWeight = state.actualWeight ?? exercise.plannedWeightValue ?? 0
        state.actualWeight = newWeight
        state.didIncreaseWeight = true
        state.hasWeightProgression = newWeight > oldWeight
        states[exercise.id] = state
        selectedExerciseID = exercise.id

        let progress = progressRecords.first { $0.exerciseName == exercise.name } ?? ExerciseProgress(exerciseName: exercise.name)
        if progress.completionsCount == 0 { modelContext.insert(progress) }
        progress.lastUsedWeightValue = newWeight
        if newWeight > (progress.bestWeightValue ?? exercise.plannedWeightValue ?? 0) {
            progress.bestWeightValue = newWeight
            progress.suggestedNextWeightValue = ProgressionService.suggestedNextWeight(currentWeight: newWeight, progressionType: exercise.progressionType)
            progress.suggestedNextWeightText = progress.suggestedNextWeightValue.map { "\(ProgressionService.formatWeight($0)) kg" }
            progress.lastProgressionReason = "Weight increased"
        }

        let warning = ProgressionService.weightMultiplier(newWeight: newWeight, referenceWeight: oldWeight) >= 2.0 ? "\nLarge increase detected. Make sure form stays controlled." : ""
        systemMessage = "\(exercise.name): \(ProgressionService.formatWeight(oldWeight)) kg → \(ProgressionService.formatWeight(newWeight)) kg\(warning)"
        showSystemMessage = true
    }

    private func completeProtocol() {
        guard let profile = profiles.first else { return }
        guard training.trainingNumber == profile.currentTrainingIndex else {
            systemMessage = "Complete Training \(profile.currentTrainingIndex) next. This protocol is locked."
            showSystemMessage = true
            return
        }
        let completedExercises = exercises.filter { (states[$0.id]?.completedSets ?? 0) + (states[$0.id]?.extraSets ?? 0) > 0 }
        var exerciseXP = 0
        var progressionBonus = 0
        var messages: [String] = []

        let perfectCompletion = !exercises.isEmpty && exercises.allSatisfy { (states[$0.id]?.completedSets ?? 0) >= $0.plannedSets }
        let completion = TrainingCompletion(trainingProtocol: training, totalXPEarned: 0, baseXPEarned: training.baseXP, exerciseXPEarned: 0, progressionBonusXPEarned: 0, rewardTokensEarned: 0, wasPerfectCompletion: perfectCompletion)
        modelContext.insert(completion)

        for exercise in completedExercises {
            let state = states[exercise.id] ?? initialState(for: exercise)
            let progress = progressRecords.first { $0.exerciseName == exercise.name } ?? ExerciseProgress(exerciseName: exercise.name)
            if progress.completionsCount == 0 { modelContext.insert(progress) }
            let result = ProgressionService.scoreExerciseCompletion(progress: progress, exercise: exercise, completedSets: state.completedSets, extraSets: state.extraSets, weight: state.actualWeight, reps: state.actualReps, durationSeconds: state.actualDurationSeconds, didIncreaseWeight: state.didIncreaseWeight)
            exerciseXP += result.xp
            progressionBonus += max(0, result.xp - ((state.completedSets + min(state.extraSets, 3)) * 10))
            messages.append(contentsOf: result.messages.map { "\(exercise.name): \($0)" })
            let totalSets = state.completedSets + state.extraSets
            for setNumber in 1...max(totalSets, 1) {
                let isExtra = setNumber > exercise.plannedSets
                modelContext.insert(ExerciseSetLog(trainingCompletion: completion, exerciseName: exercise.name, setNumber: setNumber, actualWeightValue: state.actualWeight, actualWeightText: state.actualWeight.map { ProgressionService.formatWeight($0) }, actualReps: state.actualReps, actualDurationSeconds: state.actualDurationSeconds, wasCompleted: setNumber <= totalSets, isExtraSet: isExtra, causedWeightIncrease: state.didIncreaseWeight, pointsEarned: isExtra ? 1.5 : 1, xpEarned: setNumber == 1 ? result.xp : 0))
            }
        }

        let perfectBonus = perfectCompletion ? 25 : 0
        let tokens = 1 + (perfectBonus > 0 ? 1 : 0)
        let totalXP = training.baseXP + exerciseXP + perfectBonus
        completion.totalXPEarned = totalXP
        completion.exerciseXPEarned = exerciseXP
        completion.progressionBonusXPEarned = progressionBonus + perfectBonus
        completion.rewardTokensEarned = tokens
        ProgressionService.addXP(to: profile, xp: totalXP, tokens: tokens)
        if training.trainingNumber == profile.currentTrainingIndex {
            profile.currentTrainingIndex = ProgressionService.nextTrainingIndex(after: training.orderIndex)
        }
        modelContext.insert(ActivityLog(type: "trainingCompleted", title: training.title, details: "Strength protocol completed", xpDelta: totalXP, tokenDelta: tokens))
        result = ProtocolCompletionResult(trainingTitle: training.title, weekNumber: training.weekNumber, totalXP: totalXP, tokenReward: tokens, baseXP: training.baseXP, exerciseXP: exerciseXP, progressionBonus: progressionBonus, perfectBonus: perfectBonus, highlights: messages)
    }
}

struct ProtocolCompletionResult: Identifiable {
    let id = UUID()
    let trainingTitle: String
    let weekNumber: Int
    let totalXP: Int
    let tokenReward: Int
    let baseXP: Int
    let exerciseXP: Int
    let progressionBonus: Int
    let perfectBonus: Int
    let highlights: [String]
}

struct ProtocolCompletionReportView: View {
    let result: ProtocolCompletionResult
    let onReturn: () -> Void

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("[System] Protocol Completed")
                        .font(.title.weight(.black))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("\(result.trainingTitle) · Week \(result.weekNumber)")
                        .foregroundStyle(AppTheme.textSecondary)

                    HStack {
                        StatCardView(title: "Total XP", value: "+\(result.totalXP)", icon: "bolt.fill", tint: AppTheme.warning)
                        StatCardView(title: "Tokens", value: "+\(result.tokenReward)", icon: "hexagon.fill", tint: AppTheme.cyan)
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Breakdown").font(.headline.weight(.black)).foregroundStyle(AppTheme.textPrimary)
                        reportRow("Base Protocol XP", result.baseXP)
                        reportRow("Exercise Completion XP", result.exerciseXP)
                        reportRow("Progression Bonus", result.progressionBonus)
                        reportRow("Perfect Completion", result.perfectBonus)
                    }
                    .shadowFitCard()

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Progression").font(.headline.weight(.black)).foregroundStyle(AppTheme.textPrimary)
                        if result.highlights.isEmpty {
                            Text("No new records this time. Consistency still counts.")
                                .foregroundStyle(AppTheme.textSecondary)
                        } else {
                            ForEach(result.highlights.prefix(8), id: \.self) { highlight in
                                Label(highlight, systemImage: "sparkles")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(AppTheme.warning)
                            }
                        }
                    }
                    .shadowFitCard()

                    PrimaryActionButton(title: "Return to Training", systemImage: "arrow.backward", action: onReturn)
                }
                .padding()
            }
        }
    }

    private func reportRow(_ title: String, _ value: Int) -> some View {
        HStack {
            Text(title).foregroundStyle(AppTheme.textSecondary)
            Spacer()
            Text("+\(value)").fontWeight(.black).foregroundStyle(AppTheme.warning)
        }
    }
}

struct CardioLogView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]
    @Query(sort: \CardioSession.completedAt, order: .reverse) private var sessions: [CardioSession]
    @Query private var progressRecords: [CardioProgress]
    @State private var cardioType = "running"
    @State private var durationMinutes = 30
    @State private var distanceText = ""
    @State private var inclineText = ""
    @State private var rpe = 7
    @State private var notes = ""
    private let types = ["running", "treadmill", "cycling", "elliptical", "walking", "custom"]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    reportHeader(title: "[System] Cardio Protocol", subtitle: "Log mandatory weekly cardio. Two sessions complete the weekly target.", icon: "heart.fill", tint: AppTheme.cyan)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Cardio Type")
                            .font(.headline.weight(.black))
                            .foregroundStyle(AppTheme.textPrimary)
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                            ForEach(types, id: \.self) { type in
                                Button {
                                    cardioType = type
                                } label: {
                                    HStack(spacing: 10) {
                                        Image(systemName: cardioIcon(for: type))
                                            .foregroundStyle(type == cardioType ? .white : AppTheme.cyan)
                                            .frame(width: 30, height: 30)
                                            .background(type == cardioType ? AppTheme.cyan : AppTheme.cyan.opacity(0.15))
                                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                        Text(type.capitalized)
                                            .font(.caption.weight(.black))
                                            .foregroundStyle(AppTheme.textPrimary)
                                        Spacer(minLength: 0)
                                    }
                                    .padding(10)
                                    .background(type == cardioType ? AppTheme.cyan.opacity(0.16) : AppTheme.surface.opacity(0.6))
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .stroke(type == cardioType ? AppTheme.cyan.opacity(0.7) : Color.white.opacity(0.06), lineWidth: 1)
                                    )
                                }
                                .buttonStyle(DashboardStatButtonStyle())
                            }
                        }
                    }
                    .shadowFitCard()

                    VStack(alignment: .leading, spacing: 14) {
                        Text("Session Load")
                            .font(.headline.weight(.black))
                            .foregroundStyle(AppTheme.textPrimary)
                        Stepper(value: $durationMinutes, in: 1...240) {
                            metricLine(title: "Duration", value: "\(durationMinutes) min", icon: "timer", tint: AppTheme.warning)
                        }
                        Stepper(value: $rpe, in: 1...10) {
                            metricLine(title: "Effort", value: "RPE \(rpe)", icon: "gauge.with.dots.needle.bottom.100percent", tint: AppTheme.purple)
                        }
                    }
                    .shadowFitCard()

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Optional Metrics")
                            .font(.headline.weight(.black))
                            .foregroundStyle(AppTheme.textPrimary)
                        styledInput(title: "Distance km", text: $distanceText, keyboard: .decimalPad)
                        styledInput(title: "Incline", text: $inclineText, keyboard: .decimalPad)
                        styledInput(title: "Notes", text: $notes, keyboard: .default)
                    }
                    .shadowFitCard()

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Calculated Output")
                            .font(.headline.weight(.black))
                            .foregroundStyle(AppTheme.textPrimary)
                        reportRow(icon: "speedometer", title: "Average speed", subtitle: calculatedSpeed.map { "\(String(format: "%.2f", $0)) km/h" } ?? "Add distance to calculate", tint: AppTheme.cyan)
                        reportRow(icon: "clock.fill", title: "Pace", subtitle: calculatedPace.map { "\($0 / 60):\(String(format: "%02d", $0 % 60)) / km" } ?? "Add distance to calculate", tint: AppTheme.warning)
                        reportRow(icon: "target", title: "Weekly target", subtitle: "\(min(ProgressionService.weeklyCardioSessions(from: sessions).filter(\.countedTowardMandatoryWeeklyTarget).count, 2))/2 completed before this log", tint: .green)
                    }
                    .shadowFitCard()

                    PrimaryActionButton(title: "Save Cardio", systemImage: "heart.fill") {
                        save()
                    }
                }
                .padding()
            }
            .navigationTitle("Log Cardio")
            .navigationBarTitleDisplayMode(.inline)
            .shadowFitBackground()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
        }
    }

    private var distance: Double? { Double(distanceText.replacingOccurrences(of: ",", with: ".")) }
    private var calculatedSpeed: Double? { ProgressionService.cardioSpeed(distanceKm: distance, durationMinutes: durationMinutes) }
    private var calculatedPace: Int? { ProgressionService.cardioPaceSecondsPerKm(distanceKm: distance, durationMinutes: durationMinutes) }

    private func cardioIcon(for type: String) -> String {
        switch type {
        case "running", "treadmill": "figure.run"
        case "cycling": "bicycle"
        case "elliptical": "figure.elliptical"
        case "walking": "figure.walk"
        default: "heart.fill"
        }
    }

    private func metricLine(title: String, value: String, icon: String, tint: Color) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(tint)
                .frame(width: 34, height: 34)
                .background(tint.opacity(0.16))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            Text(title)
                .font(.subheadline.weight(.black))
                .foregroundStyle(AppTheme.textPrimary)
            Spacer()
            Text(value)
                .font(.headline.weight(.black))
                .foregroundStyle(tint)
        }
    }

    private func styledInput(title: String, text: Binding<String>, keyboard: UIKeyboardType) -> some View {
        TextField(title, text: text, axis: .vertical)
            .keyboardType(keyboard)
            .textFieldStyle(.plain)
            .padding(12)
            .background(AppTheme.surface.opacity(0.82))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .foregroundStyle(AppTheme.textPrimary)
    }

    private func save() {
        guard let profile = profiles.first else { return }
        let weeklyCount = ProgressionService.weeklyCardioSessions(from: sessions).count
        let progress = progressRecords.first { $0.cardioType == cardioType } ?? CardioProgress(cardioType: cardioType)
        if progress.completionsCount == 0 { modelContext.insert(progress) }
        let result = ProgressionService.evaluateCardioSession(progress: progress, previousWeeklySessions: weeklyCount, durationMinutes: durationMinutes, distanceKm: distance, averageSpeedKmh: calculatedSpeed, paceSecondsPerKm: calculatedPace)
        let totalXP = result.sessionXP + result.progressionBonusXP
        ProgressionService.addXP(to: profile, xp: totalXP, tokens: result.tokenReward)
        modelContext.insert(CardioSession(cardioType: cardioType, durationMinutes: durationMinutes, distanceKm: distance, averageSpeedKmh: calculatedSpeed, averagePaceSecondsPerKm: calculatedPace, incline: Double(inclineText), perceivedEffortRPE: rpe, notes: notes.isEmpty ? nil : notes, xpEarned: result.sessionXP, progressionBonusXPEarned: result.progressionBonusXP, countedTowardMandatoryWeeklyTarget: result.countedTowardMandatoryWeeklyTarget))
        modelContext.insert(ActivityLog(type: "cardioCompleted", title: "Cardio logged", details: result.messages.joined(separator: ", "), xpDelta: totalXP, tokenDelta: result.tokenReward))
        dismiss()
    }
}

struct DailyQuestsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]
    @Query private var quests: [DailyQuest]
    @Query(sort: \DailyQuestCompletion.completedAt, order: .reverse) private var completions: [DailyQuestCompletion]
    @State private var questResult: QuestCompletionResult?

    var body: some View {
        NavigationStack {
            ZStack {
                ScrollView {
                    LazyVStack(spacing: 14) {
                        ForEach(quests.filter(\.isActive)) { quest in
                            let completed = isCompletedToday(quest)
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(quest.title).font(.headline.weight(.black)).foregroundStyle(AppTheme.textPrimary)
                                        Text(quest.questDescription).font(.caption).foregroundStyle(AppTheme.textSecondary)
                                    }
                                    Spacer()
                                    PillView(text: completed ? "completed" : quest.cadence, tint: completed ? .green : quest.cadence == "weekly" ? AppTheme.warning : AppTheme.blue)
                                }
                                Text("Optional • \(quest.category) • +\(quest.xpReward) XP" + (quest.tokenReward > 0 ? " • +\(quest.tokenReward) token" : ""))
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(AppTheme.textSecondary)

                                if completed {
                                    Label("Closed for today", systemImage: "checkmark.seal.fill")
                                        .font(.caption.weight(.black))
                                        .foregroundStyle(.green)
                                        .padding(.vertical, 8)
                                        .frame(maxWidth: .infinity)
                                        .background(Color.green.opacity(0.10))
                                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                } else {
                                    PrimaryActionButton(title: "Complete Quest", systemImage: "checkmark.seal.fill") { complete(quest) }
                                }
                            }
                            .shadowFitCard()
                            .opacity(completed ? 0.66 : 1)
                        }
                    }
                    .padding()
                }

                if let questResult {
                    Color.black.opacity(0.52)
                        .ignoresSafeArea()
                        .onTapGesture { self.questResult = nil }
                        .transition(.opacity)
                    QuestCompletionReportView(result: questResult) {
                        self.questResult = nil
                    }
                    .padding(.horizontal, 18)
                    .transition(.scale(scale: 0.96).combined(with: .opacity))
                }
            }
            .navigationTitle("Daily Quests")
            .shadowFitBackground()
        }
    }

    private func isCompletedToday(_ quest: DailyQuest) -> Bool {
        completions.contains {
            $0.dailyQuest?.id == quest.id && Calendar.current.isDateInToday($0.completedAt)
        }
    }

    private func complete(_ quest: DailyQuest) {
        guard let profile = profiles.first else { return }
        guard !isCompletedToday(quest) else { return }
        let awardedXP = ProgressionService.availableDailyQuestXP(existingQuestCompletions: completions, requestedXP: quest.xpReward)
        ProgressionService.addXP(to: profile, xp: awardedXP, tokens: quest.tokenReward)
        modelContext.insert(DailyQuestCompletion(dailyQuest: quest, xpEarned: awardedXP, tokenEarned: quest.tokenReward))
        modelContext.insert(ActivityLog(type: "questCompleted", title: quest.title, details: "Optional daily quest", xpDelta: awardedXP, tokenDelta: quest.tokenReward))
        questResult = QuestCompletionResult(title: quest.title, xp: awardedXP, token: quest.tokenReward, didHitCap: awardedXP < quest.xpReward)
    }
}

struct QuestCompletionResult: Identifiable {
    let id = UUID()
    let title: String
    let xp: Int
    let token: Int
    let didHitCap: Bool
}

struct QuestCompletionReportView: View {
    let result: QuestCompletionResult
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.title3.weight(.black))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(AppTheme.glowGradient)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                VStack(alignment: .leading, spacing: 4) {
                    Text("[System] Quest Completed")
                        .font(.caption.weight(.black))
                        .foregroundStyle(AppTheme.cyan)
                    Text(result.title)
                        .font(.title3.weight(.black))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("Optional daily progress logged.")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
            }

            HStack(spacing: 10) {
                rewardMetric(title: "XP", value: "+\(result.xp)", icon: "sparkles", tint: AppTheme.warning)
                rewardMetric(title: "Tokens", value: "+\(result.token)", icon: "hexagon.fill", tint: AppTheme.cyan)
            }

            if result.didHitCap {
                Label("Daily quest XP cap reached.", systemImage: "exclamationmark.triangle.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.warning)
            }

            PrimaryActionButton(title: "Claim", systemImage: "checkmark") {
                onClose()
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(AppTheme.elevatedSurface.opacity(0.98))
                .overlay(AppTheme.glowGradient.opacity(0.10))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(AppTheme.cyan.opacity(0.38), lineWidth: 1)
        )
        .shadow(color: AppTheme.cyan.opacity(0.24), radius: 22, y: 10)
        .shadow(color: Color.black.opacity(0.42), radius: 22, y: 12)
    }

    private func rewardMetric(title: String, value: String, icon: String, tint: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(tint)
            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.headline.weight(.black))
                    .foregroundStyle(AppTheme.textPrimary)
                Text(title)
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textSecondary)
            }
            Spacer()
        }
        .padding(10)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

struct SystemNoticeOverlay: View {
    let title: String
    let message: String
    let icon: String
    let tint: Color
    let actionTitle: String
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: icon)
                    .font(.title3.weight(.black))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(tint.opacity(0.9))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                VStack(alignment: .leading, spacing: 5) {
                    Text(title)
                        .font(.headline.weight(.black))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(message)
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
            }

            PrimaryActionButton(title: actionTitle, systemImage: "checkmark", action: onClose)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(AppTheme.elevatedSurface.opacity(0.98))
                .overlay(AppTheme.glowGradient.opacity(0.10))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(tint.opacity(0.42), lineWidth: 1)
        )
        .shadow(color: tint.opacity(0.24), radius: 22, y: 10)
        .shadow(color: Color.black.opacity(0.42), radius: 22, y: 12)
    }
}

struct ResetProgressOverlay: View {
    @Binding var resetText: String
    let onCancel: () -> Void
    let onConfirm: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "trash.fill")
                    .font(.title3.weight(.black))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(Color.red.opacity(0.9))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                VStack(alignment: .leading, spacing: 5) {
                    Text("[Warning] Reset Progress")
                        .font(.headline.weight(.black))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("This clears XP, tokens, penalties, completions, cardio logs, quest completions, food logs, rewards history, and exercise mastery. Type RESET to confirm.")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            TextField("RESET", text: $resetText)
                .textFieldStyle(.plain)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.characters)
                .padding(12)
                .background(AppTheme.surface.opacity(0.82))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .foregroundStyle(AppTheme.textPrimary)

            HStack(spacing: 10) {
                Button(action: onCancel) {
                    Text("Cancel")
                        .font(.headline.weight(.black))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(AppTheme.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(AppTheme.textPrimary)

                Button(action: onConfirm) {
                    Text("Reset")
                        .font(.headline.weight(.black))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.red.opacity(resetText == "RESET" ? 0.9 : 0.35))
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(.white)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(AppTheme.elevatedSurface.opacity(0.98))
                .overlay(Color.red.opacity(0.08))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.red.opacity(0.42), lineWidth: 1)
        )
        .shadow(color: Color.red.opacity(0.22), radius: 22, y: 10)
        .shadow(color: Color.black.opacity(0.42), radius: 22, y: 12)
    }
}

struct PenaltyReportView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]
    @State private var penaltyType = "missedStrengthTraining"
    @State private var reason = "Missed mandatory training"
    private let types: [(id: String, title: String, subtitle: String, icon: String, xp: String)] = [
        ("missedStrengthTraining", "Missed Strength", "Mandatory protocol was missed.", "figure.strengthtraining.traditional", "-30 XP"),
        ("missedCardioTraining", "Missed Cardio", "Weekly cardio target was missed.", "heart.slash.fill", "-20 XP"),
        ("manual", "Manual Report", "Custom game-like penalty entry.", "exclamationmark.triangle.fill", "-10 XP")
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    reportHeader(title: "[Warning] Penalty Report", subtitle: "Manual debt report for missed mandatory training.", icon: "exclamationmark.triangle.fill", tint: .red)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Report Type")
                            .font(.headline.weight(.black))
                            .foregroundStyle(AppTheme.textPrimary)
                        ForEach(types, id: \.id) { type in
                            Button {
                                penaltyType = type.id
                                reason = defaultReason(for: type.id)
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: type.icon)
                                        .foregroundStyle(type.id == penaltyType ? .white : .red)
                                        .frame(width: 36, height: 36)
                                        .background(type.id == penaltyType ? Color.red : Color.red.opacity(0.15))
                                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(type.title)
                                            .font(.subheadline.weight(.black))
                                            .foregroundStyle(AppTheme.textPrimary)
                                        Text(type.subtitle)
                                            .font(.caption)
                                            .foregroundStyle(AppTheme.textSecondary)
                                    }
                                    Spacer()
                                    PillView(text: type.xp, tint: .red)
                                }
                                .padding(10)
                                .background(type.id == penaltyType ? Color.red.opacity(0.16) : AppTheme.surface.opacity(0.6))
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .stroke(type.id == penaltyType ? Color.red.opacity(0.7) : Color.white.opacity(0.06), lineWidth: 1)
                                )
                            }
                            .buttonStyle(DashboardStatButtonStyle())
                        }
                    }
                    .shadowFitCard()

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Reason")
                            .font(.headline.weight(.black))
                            .foregroundStyle(AppTheme.textPrimary)
                        TextField("Reason", text: $reason, axis: .vertical)
                            .textFieldStyle(.plain)
                            .padding(12)
                            .background(AppTheme.surface.opacity(0.82))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .foregroundStyle(AppTheme.textPrimary)
                        Label("Sick, recovery, and valid rest days should not be penalized.", systemImage: "shield.checkered")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.warning)
                    }
                    .shadowFitCard()

                    PrimaryActionButton(title: "Submit Report", systemImage: "exclamationmark.triangle.fill") {
                        save()
                    }
                }
                .padding()
            }
            .navigationTitle("Report Missed")
            .navigationBarTitleDisplayMode(.inline)
            .shadowFitBackground()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
        }
    }

    private func defaultReason(for type: String) -> String {
        switch type {
        case "missedCardioTraining": "Missed mandatory cardio"
        case "manual": "Manual penalty report"
        default: "Missed mandatory strength training"
        }
    }

    private func save() {
        guard let profile = profiles.first else { return }
        let xpPenalty = ProgressionService.applyPenalty(to: profile, type: penaltyType)
        modelContext.insert(PenaltyReport(reason: reason, penaltyType: penaltyType, xpPenalty: xpPenalty, penaltyDebtAdded: 1))
        modelContext.insert(ActivityLog(type: "penaltyReported", title: "[Warning] Missed mandatory training reported", details: reason, xpDelta: xpPenalty, tokenDelta: 0))
        dismiss()
    }
}

struct RestDayReportView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var note = "Recovery day"

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    reportHeader(title: "[System] Rest Day", subtitle: "Mark today as a valid recovery day. No XP penalty is applied.", icon: "moon.zzz.fill", tint: AppTheme.cyan)

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Recovery Protocol")
                            .font(.headline.weight(.black))
                            .foregroundStyle(AppTheme.textPrimary)
                        reportRow(icon: "checkmark.shield.fill", title: "Penalty safe", subtitle: "This is not a missed training report.", tint: .green)
                        reportRow(icon: "figure.walk", title: "Light activity only", subtitle: "Walking or mobility is fine if recovery stays controlled.", tint: AppTheme.warning)
                        reportRow(icon: "heart.fill", title: "Cardio target remains", subtitle: "Weekly cardio still counts unless this is sick/recovery/deload.", tint: AppTheme.cyan)
                    }
                    .shadowFitCard()

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Note")
                            .font(.headline.weight(.black))
                            .foregroundStyle(AppTheme.textPrimary)
                        TextField("Optional note", text: $note, axis: .vertical)
                            .textFieldStyle(.plain)
                            .padding(12)
                            .background(AppTheme.surface.opacity(0.82))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .foregroundStyle(AppTheme.textPrimary)
                    }
                    .shadowFitCard()

                    PrimaryActionButton(title: "Confirm Rest Day", systemImage: "moon.zzz.fill") {
                        save()
                    }
                }
                .padding()
            }
            .navigationTitle("Rest Day")
            .navigationBarTitleDisplayMode(.inline)
            .shadowFitBackground()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
        }
    }

    private func save() {
        modelContext.insert(ActivityLog(type: "restDay", title: "[System] Rest Day", details: note.isEmpty ? "Valid recovery day" : note, xpDelta: 0, tokenDelta: 0))
        dismiss()
    }
}

private func reportHeader(title: String, subtitle: String, icon: String, tint: Color) -> some View {
    HStack(spacing: 14) {
        Image(systemName: icon)
            .font(.title2.weight(.black))
            .foregroundStyle(.white)
            .frame(width: 54, height: 54)
            .background(tint.opacity(0.9))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .shadow(color: tint.opacity(0.4), radius: 14)
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.title2.weight(.black))
                .foregroundStyle(AppTheme.textPrimary)
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
        }
        Spacer()
    }
    .shadowFitCard()
}

private func reportRow(icon: String, title: String, subtitle: String, tint: Color) -> some View {
    HStack(spacing: 12) {
        Image(systemName: icon)
            .foregroundStyle(tint)
            .frame(width: 34, height: 34)
            .background(tint.opacity(0.16))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.subheadline.weight(.black))
                .foregroundStyle(AppTheme.textPrimary)
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
        }
    }
}

struct RewardsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]
    @Query(sort: \Reward.costTokens) private var rewards: [Reward]
    @State private var message = ""
    let wrapInNavigation: Bool

    init(wrapInNavigation: Bool = true) {
        self.wrapInNavigation = wrapInNavigation
    }

    private var profile: UserProfile? { profiles.first }

    var body: some View {
        if wrapInNavigation {
            NavigationStack {
                rewardsContent
            }
        } else {
            rewardsContent
        }
    }

    private var rewardsContent: some View {
        ZStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Reward Tokens")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(AppTheme.textSecondary)
                            Text("\(profile?.rewardTokens ?? 0)")
                                .font(.largeTitle.weight(.black))
                                .foregroundStyle(AppTheme.textPrimary)
                        }
                        Spacer()
                        Image(systemName: "hexagon.fill")
                            .font(.system(size: 44))
                            .foregroundStyle(AppTheme.warning)
                    }
                    .shadowFitCard()

                    ForEach(rewards.filter(\.isActive)) { reward in
                        rewardCard(reward)
                    }
                }
                .padding()
            }
            if !message.isEmpty {
                Color.black.opacity(0.52)
                    .ignoresSafeArea()
                    .onTapGesture { message = "" }
                SystemNoticeOverlay(title: "[System] Reward Redeemed", message: message, icon: "gift.fill", tint: AppTheme.warning, actionTitle: "Done") {
                    message = ""
                }
                .padding(.horizontal, 18)
            }
        }
        .navigationTitle("Rewards")
        .shadowFitBackground()
    }

    private func rewardCard(_ reward: Reward) -> some View {
        let canRedeem = profile.map { ProgressionService.canRedeem(reward, with: $0) } ?? false
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(reward.title)
                        .font(.headline.weight(.black))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(reward.rewardDescription)
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
                PillView(text: reward.category, tint: AppTheme.blue)
            }
            HStack {
                Label("\(reward.costTokens) tokens", systemImage: "hexagon.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.warning)
                Spacer()
                Button("Redeem") { redeem(reward) }
                    .buttonStyle(.borderedProminent)
                    .tint(canRedeem ? AppTheme.purple : .gray)
                    .disabled(!canRedeem)
            }
        }
        .shadowFitCard()
    }

    private func redeem(_ reward: Reward) {
        guard let profile, ProgressionService.redeem(reward, from: profile) else { return }
        modelContext.insert(RewardRedemption(rewardTitle: reward.title, costTokens: reward.costTokens))
        modelContext.insert(ActivityLog(type: "rewardRedeemed", title: reward.title, details: "Reward redeemed", xpDelta: 0, tokenDelta: -reward.costTokens))
        message = "\(reward.title)\n-\(reward.costTokens) tokens"
    }
}

struct CalendarLogView: View {
    @Query(sort: \ActivityLog.date, order: .reverse) private var logs: [ActivityLog]
    @Query(sort: \TrainingCompletion.completedAt, order: .reverse) private var trainingCompletions: [TrainingCompletion]
    @Query private var setLogs: [ExerciseSetLog]
    @Query(sort: \CardioSession.completedAt, order: .reverse) private var cardioSessions: [CardioSession]
    @Query(sort: \DailyQuestCompletion.completedAt, order: .reverse) private var questCompletions: [DailyQuestCompletion]
    @Query(sort: \PenaltyReport.reportedDate, order: .reverse) private var penalties: [PenaltyReport]
    @State private var selectedDate = Date()
    @State private var visibleMonth = Date()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    monthHeader
                    weekdayHeader
                    monthGrid
                    dayDetails
                }
                .padding()
            }
            .navigationTitle("Calendar")
            .shadowFitBackground()
        }
    }

    private var monthHeader: some View {
        HStack {
            Button { visibleMonth = Calendar.current.date(byAdding: .month, value: -1, to: visibleMonth) ?? visibleMonth } label: {
                Image(systemName: "chevron.left")
            }
            Spacer()
            Text(visibleMonth.formatted(.dateTime.month(.wide).year()))
                .font(.title2.weight(.black))
                .foregroundStyle(AppTheme.textPrimary)
            Spacer()
            Button { visibleMonth = Calendar.current.date(byAdding: .month, value: 1, to: visibleMonth) ?? visibleMonth } label: {
                Image(systemName: "chevron.right")
            }
        }
        .buttonStyle(.bordered)
    }

    private var weekdayHeader: some View {
        let days = Calendar.current.shortStandaloneWeekdaySymbols
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 8) {
            ForEach(days, id: \.self) { day in
                Text(day)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
    }

    private var monthGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 8) {
            ForEach(monthCells, id: \.self) { date in
                if let date {
                    Button { selectedDate = date } label: {
                        VStack(spacing: 5) {
                            Text("\(Calendar.current.component(.day, from: date))")
                                .font(.subheadline.weight(.black))
                                .foregroundStyle(Calendar.current.isDate(date, inSameDayAs: selectedDate) ? .white : AppTheme.textPrimary)
                            indicatorRow(for: date)
                        }
                        .frame(height: 46)
                        .frame(maxWidth: .infinity)
                        .background(dayBackground(date))
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                    .buttonStyle(.plain)
                } else {
                    Color.clear.frame(height: 46)
                }
            }
        }
    }

    private var dayDetails: some View {
        let dayLogs = logs.filter { Calendar.current.isDate($0.date, inSameDayAs: selectedDate) }
        let dayTraining = trainingCompletions.filter { Calendar.current.isDate($0.completedAt, inSameDayAs: selectedDate) }
        let dayCardio = cardioSessions.filter { Calendar.current.isDate($0.completedAt, inSameDayAs: selectedDate) }
        let dayQuests = questCompletions.filter { Calendar.current.isDate($0.completedAt, inSameDayAs: selectedDate) }
        let dayPenalties = penalties.filter { Calendar.current.isDate($0.reportedDate, inSameDayAs: selectedDate) }
        let xp = dayLogs.reduce(0) { $0 + $1.xpDelta }
        let tokens = dayLogs.reduce(0) { $0 + $1.tokenDelta }

        return VStack(alignment: .leading, spacing: 14) {
            Text(selectedDate.formatted(date: .abbreviated, time: .omitted))
                .font(.headline.weight(.black))
                .foregroundStyle(AppTheme.textPrimary)
            Text("XP: \(xp >= 0 ? "+" : "")\(xp) • Tokens: \(tokens >= 0 ? "+" : "")\(tokens)")
                .font(.caption.weight(.bold))
                .foregroundStyle(AppTheme.warning)

            ForEach(dayTraining) { completion in
                VStack(alignment: .leading, spacing: 8) {
                    Text("Strength: \(completion.trainingProtocol?.title ?? "Training completed")")
                        .font(.subheadline.weight(.black))
                        .foregroundStyle(AppTheme.textPrimary)
                    ForEach(setSummary(for: completion), id: \.self) { line in
                        Text(line)
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }
            }

            ForEach(dayCardio) { session in
                Text("Cardio: \(session.cardioType.capitalized) • \(session.durationMinutes) min" + (session.distanceKm.map { " • \(String(format: "%.1f", $0)) km" } ?? ""))
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.cyan)
            }

            ForEach(dayQuests) { quest in
                Text("Quest: \(quest.dailyQuest?.title ?? "Daily Quest")")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.blue)
            }

            ForEach(dayPenalties) { penalty in
                Text("Penalty: \(penalty.reason)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.red)
            }

            if dayLogs.contains(where: { $0.type == "restDay" }) {
                Text("Rest Day")
                    .font(.caption.weight(.black))
                    .foregroundStyle(AppTheme.warning)
            }

            if dayLogs.isEmpty {
                Text("No activity logged for this day.")
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .shadowFitCard()
    }

    private var monthCells: [Date?] {
        let calendar = Calendar.current
        guard let interval = calendar.dateInterval(of: .month, for: visibleMonth),
              let range = calendar.range(of: .day, in: .month, for: visibleMonth) else { return [] }
        let firstWeekday = calendar.component(.weekday, from: interval.start) - 1
        let dates = range.compactMap { calendar.date(byAdding: .day, value: $0 - 1, to: interval.start) }
        return Array(repeating: nil, count: firstWeekday) + dates
    }

    private func dayBackground(_ date: Date) -> Color {
        if Calendar.current.isDate(date, inSameDayAs: selectedDate) { return AppTheme.purple.opacity(0.75) }
        if Calendar.current.isDateInToday(date) { return AppTheme.blue.opacity(0.24) }
        return AppTheme.surface.opacity(0.9)
    }

    private func indicatorRow(for date: Date) -> some View {
        HStack(spacing: 3) {
            if logs.contains(where: { Calendar.current.isDate($0.date, inSameDayAs: date) && $0.type == "trainingCompleted" }) { Circle().fill(AppTheme.purple).frame(width: 5, height: 5) }
            if logs.contains(where: { Calendar.current.isDate($0.date, inSameDayAs: date) && $0.type == "cardioCompleted" }) { Circle().fill(AppTheme.cyan).frame(width: 5, height: 5) }
            if logs.contains(where: { Calendar.current.isDate($0.date, inSameDayAs: date) && $0.type == "questCompleted" }) { Circle().fill(AppTheme.blue).frame(width: 5, height: 5) }
            if logs.contains(where: { Calendar.current.isDate($0.date, inSameDayAs: date) && $0.type == "penaltyReported" }) { Circle().fill(Color.red).frame(width: 5, height: 5) }
            if logs.contains(where: { Calendar.current.isDate($0.date, inSameDayAs: date) && $0.type == "restDay" }) { Circle().fill(AppTheme.warning).frame(width: 5, height: 5) }
        }
    }

    private func setSummary(for completion: TrainingCompletion) -> [String] {
        let logs = setLogs.filter { $0.trainingCompletion?.id == completion.id }
        let grouped = Dictionary(grouping: logs, by: \.exerciseName)
        return grouped.keys.sorted().map { name in
            let rows = grouped[name] ?? []
            let regular = rows.filter { !$0.isExtraSet }.count
            let extra = rows.filter(\.isExtraSet).count
            let first = rows.first
            let weight = first?.actualWeightText ?? first?.actualWeightValue.map { ProgressionService.formatWeight($0) } ?? "-"
            let effort = first?.actualReps.map { "\($0) reps" } ?? first?.actualDurationSeconds.map { "\($0)s" } ?? ""
            return "- \(name): \(weight) kg, \(regular) sets" + (extra > 0 ? ", +\(extra) extra" : "") + (effort.isEmpty ? "" : ", \(effort)")
        }
    }
}

struct ProgressExportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    static var writableContentTypes: [UTType] { [.json] }
    var data: Data

    init() {
        self.data = Data()
    }

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

enum ProgressExportService {
    struct Payload: Codable {
        let exportVersion: Int
        let exportedAt: Date
        let appName: String
        let schemaVersion: String
        let profile: ProfilePayload?
        let exercises: [ExercisePayload]
        let cardio: [CardioPayload]
        let activities: [ActivityPayload]
    }

    struct ProfilePayload: Codable {
        let level: Int
        let currentXP: Int
        let totalXP: Int
        let rankCode: String
        let rewardTokens: Int
        let penaltyDebt: Int
        let currentTrainingIndex: Int
    }

    struct ExercisePayload: Codable {
        let exerciseName: String
        let rankCode: String
        let exerciseXP: Int
        let bestWeightValue: Double?
        let bestReps: Int?
        let bestDurationSeconds: Int?
        let bestVolume: Double?
        let suggestedNextWeightValue: Double?
        let suggestedNextWeightText: String?
        let lastUsedWeightValue: Double?
        let bestCompletedSets: Int
        let extraSetStreak: Int
        let lastProgressionReason: String?
    }

    struct CardioPayload: Codable {
        let cardioType: String
        let rankCode: String
        let cardioXP: Int
        let bestDistanceKm: Double?
        let bestDurationMinutes: Int?
        let bestAverageSpeedKmh: Double?
        let bestPaceSecondsPerKm: Int?
        let completionsCount: Int
    }

    struct ActivityPayload: Codable {
        let date: Date
        let type: String
        let title: String
        let details: String?
        let xpDelta: Int
        let tokenDelta: Int
    }

    static func document(profile: UserProfile?, exercises: [ExerciseProgress], cardio: [CardioProgress], activities: [ActivityLog]) throws -> ProgressExportDocument {
        let payload = Payload(
            exportVersion: 1,
            exportedAt: .now,
            appName: "ShadowFit",
            schemaVersion: "ShadowFitTrainingV2",
            profile: profile.map { ProfilePayload(level: $0.level, currentXP: $0.currentXP, totalXP: $0.totalXP, rankCode: $0.rankCode, rewardTokens: $0.rewardTokens, penaltyDebt: $0.penaltyDebt, currentTrainingIndex: $0.currentTrainingIndex) },
            exercises: exercises.map { ExercisePayload(exerciseName: $0.exerciseName, rankCode: $0.rankCode, exerciseXP: $0.exerciseXP, bestWeightValue: $0.bestWeightValue, bestReps: $0.bestReps, bestDurationSeconds: $0.bestDurationSeconds, bestVolume: $0.bestVolume, suggestedNextWeightValue: $0.suggestedNextWeightValue, suggestedNextWeightText: $0.suggestedNextWeightText, lastUsedWeightValue: $0.lastUsedWeightValue, bestCompletedSets: $0.bestCompletedSets, extraSetStreak: $0.extraSetStreak, lastProgressionReason: $0.lastProgressionReason) },
            cardio: cardio.map { CardioPayload(cardioType: $0.cardioType, rankCode: $0.rankCode, cardioXP: $0.cardioXP, bestDistanceKm: $0.bestDistanceKm, bestDurationMinutes: $0.bestDurationMinutes, bestAverageSpeedKmh: $0.bestAverageSpeedKmh, bestPaceSecondsPerKm: $0.bestPaceSecondsPerKm, completionsCount: $0.completionsCount) },
            activities: activities.map { ActivityPayload(date: $0.date, type: $0.type, title: $0.title, details: $0.details, xpDelta: $0.xpDelta, tokenDelta: $0.tokenDelta) }
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return ProgressExportDocument(data: try encoder.encode(payload))
    }

    static func payload(from data: Data) throws -> Payload {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(Payload.self, from: data)
    }
}

struct ProfileView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]
    @Query(sort: \TrainingCompletion.completedAt, order: .reverse) private var completions: [TrainingCompletion]
    @Query private var setLogs: [ExerciseSetLog]
    @Query private var cardioSessions: [CardioSession]
    @Query private var questCompletions: [DailyQuestCompletion]
    @Query private var penalties: [PenaltyReport]
    @Query private var rewardRedemptions: [RewardRedemption]
    @Query private var foodEntries: [FoodEntry]
    @Query(sort: \CardioProgress.cardioXP, order: .reverse) private var cardioProgress: [CardioProgress]
    @Query(sort: \ExerciseProgress.exerciseXP, order: .reverse) private var exerciseProgress: [ExerciseProgress]
    @Query(sort: \ActivityLog.createdAt, order: .reverse) private var activityLogs: [ActivityLog]
    @State private var exportDocument = ProgressExportDocument()
    @State private var showExporter = false
    @State private var showImporter = false
    @State private var showResetDialog = false
    @State private var resetConfirmationText = ""
    @State private var systemMessage = ""
    @State private var showSystemMessage = false

    var body: some View {
        NavigationStack {
            ZStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        if let profile = profiles.first {
                            HStack(spacing: 16) {
                                RankBadgeView(profile: profile)
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(profile.displayName).font(.title2.weight(.black)).foregroundStyle(AppTheme.textPrimary)
                                    Text("Total XP: \(profile.totalXP)").foregroundStyle(AppTheme.textSecondary)
                                    Text("Tokens: \(profile.rewardTokens) • Debt: \(profile.penaltyDebt)").foregroundStyle(AppTheme.textSecondary)
                                    Text("Completed protocols: \(completions.count)").foregroundStyle(AppTheme.textSecondary)
                                }
                                Spacer()
                            }
                            .shadowFitCard()

                            PrimaryActionButton(title: "Export Progress", systemImage: "square.and.arrow.up") {
                                exportProgress()
                            }

                            HStack(spacing: 12) {
                                Button {
                                    showImporter = true
                                } label: {
                                    Label("Import Progress", systemImage: "square.and.arrow.down")
                                        .font(.subheadline.weight(.black))
                                        .frame(maxWidth: .infinity)
                                        .padding()
                                        .background(AppTheme.elevatedSurface)
                                        .clipShape(RoundedRectangle(cornerRadius: 14))
                                }
                                .buttonStyle(.plain)
                                .foregroundStyle(AppTheme.textPrimary)

                                Button(role: .destructive) {
                                    resetConfirmationText = ""
                                    showResetDialog = true
                                } label: {
                                    Label("Reset Progress", systemImage: "trash")
                                        .font(.subheadline.weight(.black))
                                        .frame(maxWidth: .infinity)
                                        .padding()
                                        .background(Color.red.opacity(0.18))
                                        .clipShape(RoundedRectangle(cornerRadius: 14))
                                }
                                .buttonStyle(.plain)
                                .foregroundStyle(Color.red.opacity(0.95))
                            }
                        }

                        VStack(alignment: .leading, spacing: 12) {
                            Text("Cardio Progress").font(.headline.weight(.black)).foregroundStyle(AppTheme.textPrimary)
                            if let cardio = cardioProgress.first {
                                Text("Rank \(cardio.rankCode) • \(cardio.cardioXP) XP • \(cardio.completionsCount) sessions")
                                    .foregroundStyle(AppTheme.textSecondary)
                            } else {
                                Text("No cardio logged yet.").foregroundStyle(AppTheme.textSecondary)
                            }
                        }
                        .shadowFitCard()

                        VStack(alignment: .leading, spacing: 12) {
                            Text("Exercise Mastery").font(.headline.weight(.black)).foregroundStyle(AppTheme.textPrimary)
                            ForEach(exerciseProgress.prefix(12)) { progress in
                                HStack {
                                    Text(progress.exerciseName).font(.subheadline.weight(.bold)).foregroundStyle(AppTheme.textPrimary)
                                    Spacer()
                                    Text("\(progress.rankCode) • \(progress.exerciseXP) XP").font(.caption.weight(.black)).foregroundStyle(AppTheme.warning)
                                }
                            }
                        }
                        .shadowFitCard()
                    }
                    .padding()
                }

                if showResetDialog {
                    Color.black.opacity(0.52).ignoresSafeArea()
                    ResetProgressOverlay(resetText: $resetConfirmationText, onCancel: { showResetDialog = false }) {
                        if resetConfirmationText == "RESET" {
                            showResetDialog = false
                            resetAllProgress()
                        } else {
                            showResetDialog = false
                            showMessage("[Warning] Reset cancelled. Confirmation text did not match.")
                        }
                    }
                    .padding(.horizontal, 18)
                }

                if showSystemMessage {
                    Color.black.opacity(0.52)
                        .ignoresSafeArea()
                        .onTapGesture { showSystemMessage = false }
                    SystemNoticeOverlay(title: systemMessage.hasPrefix("[Warning]") ? "[Warning]" : "[System]", message: systemMessage, icon: systemMessage.hasPrefix("[Warning]") ? "exclamationmark.triangle.fill" : "checkmark.seal.fill", tint: systemMessage.hasPrefix("[Warning]") ? .red : AppTheme.cyan, actionTitle: "OK") {
                        showSystemMessage = false
                    }
                    .padding(.horizontal, 18)
                }
            }
            .navigationTitle("Profile")
            .shadowFitBackground()
            .fileExporter(
                isPresented: $showExporter,
                document: exportDocument,
                contentType: .json,
                defaultFilename: exportFilename
            ) { result in
                switch result {
                case .success:
                    showMessage("[System] Progress export ready")
                case .failure(let error):
                    showMessage("[Warning] Export failed: \(error.localizedDescription)")
                }
            }
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json], allowsMultipleSelection: false) { result in
                importProgress(result)
            }
        }
    }

    private var exportFilename: String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return "shadowfit-progress-\(formatter.string(from: .now)).json"
    }

    private func exportProgress() {
        do {
            exportDocument = try ProgressExportService.document(profile: profiles.first, exercises: Array(exerciseProgress), cardio: Array(cardioProgress), activities: Array(activityLogs))
            showExporter = true
        } catch {
            showMessage("[Warning] Export failed: \(error.localizedDescription)")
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
            try applyImportedProgress(payload)
            showMessage("[System] Progress imported")
        } catch {
            showMessage("[Warning] Import failed: \(error.localizedDescription)")
        }
    }

    private func applyImportedProgress(_ payload: ProgressExportService.Payload) throws {
        guard payload.exportVersion == 1 else {
            throw ProgressPersistenceError.unsupportedVersion
        }

        if let importedProfile = payload.profile {
            let profile = profiles.first ?? UserProfile()
            profile.level = max(1, importedProfile.level)
            profile.currentXP = max(0, importedProfile.currentXP)
            profile.totalXP = max(0, importedProfile.totalXP)
            profile.rankCode = ProgressionService.rankCode(for: profile.level)
            profile.rewardTokens = max(0, importedProfile.rewardTokens)
            profile.penaltyDebt = max(0, importedProfile.penaltyDebt)
            profile.currentTrainingIndex = min(max(importedProfile.currentTrainingIndex, 1), 11)
            if profiles.first == nil {
                modelContext.insert(profile)
            }
        }

        for importedExercise in payload.exercises {
            let progress = exerciseProgress.first { $0.exerciseName == importedExercise.exerciseName } ?? ExerciseProgress(exerciseName: importedExercise.exerciseName)
            progress.rankCode = importedExercise.rankCode
            progress.exerciseXP = max(0, importedExercise.exerciseXP)
            progress.bestWeightValue = importedExercise.bestWeightValue
            progress.bestReps = importedExercise.bestReps
            progress.bestDurationSeconds = importedExercise.bestDurationSeconds
            progress.bestVolume = importedExercise.bestVolume
            progress.suggestedNextWeightValue = importedExercise.suggestedNextWeightValue
            progress.suggestedNextWeightText = importedExercise.suggestedNextWeightText
            progress.lastUsedWeightValue = importedExercise.lastUsedWeightValue
            progress.bestCompletedSets = importedExercise.bestCompletedSets
            progress.extraSetStreak = importedExercise.extraSetStreak
            progress.lastProgressionReason = importedExercise.lastProgressionReason
            if !exerciseProgress.contains(where: { $0.exerciseName == importedExercise.exerciseName }) {
                modelContext.insert(progress)
            }
        }

        for importedCardio in payload.cardio {
            let progress = cardioProgress.first { $0.cardioType == importedCardio.cardioType } ?? CardioProgress(cardioType: importedCardio.cardioType)
            progress.rankCode = importedCardio.rankCode
            progress.cardioXP = max(0, importedCardio.cardioXP)
            progress.bestDistanceKm = importedCardio.bestDistanceKm
            progress.bestDurationMinutes = importedCardio.bestDurationMinutes
            progress.bestAverageSpeedKmh = importedCardio.bestAverageSpeedKmh
            progress.bestPaceSecondsPerKm = importedCardio.bestPaceSecondsPerKm
            progress.completionsCount = max(0, importedCardio.completionsCount)
            if !cardioProgress.contains(where: { $0.cardioType == importedCardio.cardioType }) {
                modelContext.insert(progress)
            }
        }

        modelContext.insert(ActivityLog(type: "progressImported", title: "[System] Progress imported", details: "Imported export version \(payload.exportVersion)."))
        try modelContext.save()
    }

    private func resetAllProgress() {
        for profile in profiles {
            profile.level = 1
            profile.currentXP = 0
            profile.totalXP = 0
            profile.rankCode = "E"
            profile.rewardTokens = 0
            profile.penaltyDebt = 0
            profile.currentTrainingIndex = 1
        }

        delete(completions)
        delete(setLogs)
        delete(cardioSessions)
        delete(cardioProgress)
        delete(questCompletions)
        delete(penalties)
        delete(rewardRedemptions)
        delete(foodEntries)
        delete(exerciseProgress)
        delete(activityLogs)
        modelContext.insert(ActivityLog(type: "progressReset", title: "[System] Progress reset", details: "All local progression data was reset."))

        do {
            try modelContext.save()
            showMessage("[System] Progress reset complete")
        } catch {
            showMessage("[Warning] Reset failed: \(error.localizedDescription)")
        }
    }

    private func delete<T: PersistentModel>(_ items: [T]) {
        for item in items {
            modelContext.delete(item)
        }
    }

    private func showMessage(_ message: String) {
        systemMessage = message
        showSystemMessage = true
    }
}

enum ProgressPersistenceError: LocalizedError {
    case unsupportedVersion

    var errorDescription: String? {
        "This progress file uses an unsupported export version."
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [UserProfile.self, TrainingProtocol.self, TrainingExercise.self, ExerciseProgress.self, TrainingCompletion.self, ExerciseSetLog.self, CardioProtocol.self, CardioSession.self, CardioProgress.self, DailyQuest.self, DailyQuestCompletion.self, PenaltyReport.self, ActivityLog.self, Reward.self, RewardRedemption.self, FoodEntry.self, NutritionGoal.self], inMemory: true)
}
