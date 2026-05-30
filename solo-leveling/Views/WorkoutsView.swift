import SwiftUI
import SwiftData

struct WorkoutsView: View {
    @Query private var sessions: [TrainingSession]
    @Query private var exercises: [TrainingExercise]

    private var sortedSessions: [TrainingSession] {
        sessions.sorted { ($0.week, $0.day, $0.title) < ($1.week, $1.day, $1.title) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 14) {
                    ForEach(sortedSessions) { session in
                        NavigationLink {
                            TrainingDetailView(session: session)
                        } label: {
                            TrainingSessionCardView(
                                session: session,
                                exerciseCount: exercises.filter { $0.sessionID == session.id }.count
                            )
                        }
                        .buttonStyle(DashboardStatButtonStyle())
                    }
                }
                .padding()
            }
            .navigationTitle("Training Protocols")
            .shadowFitBackground()
        }
    }
}
