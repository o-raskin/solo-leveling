import SwiftUI
import SwiftData

struct ProfileView: View {
    @Query private var profiles: [UserProfile]

    var body: some View {
        if let profile = profiles.first {
            VStack(spacing: 16) {
                LevelBadgeView(level: profile.level)
                Text(profile.displayName)
                    .font(.title.weight(.black))
                XPProgressBar(currentXP: profile.currentXP, neededXP: ProgressionService.xpNeeded(for: profile.level))
            }
            .padding()
            .shadowFitBackground()
        } else {
            EmptyStateView(title: "No Profile", message: "A hunter profile will be created on first launch.", icon: "person.crop.circle")
                .padding()
                .shadowFitBackground()
        }
    }
}
