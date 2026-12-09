import SwiftUI

private struct OptionalNavigationSubtitle: ViewModifier {
    let subtitle: String?

    func body(content: Content) -> some View {
        if let subtitle, !subtitle.isEmpty {
            content.navigationSubtitle(Text(subtitle))
        } else {
            content
        }
    }
}

extension View {
    /// Root tab screen chrome: expanded large title, optional subtitle and the hunter backdrop.
    func hunterRootScreen(title: String, subtitle: String? = nil) -> some View {
        navigationTitle(title)
            .modifier(OptionalNavigationSubtitle(subtitle: subtitle))
            .navigationBarTitleDisplayMode(.large)
            .shadowFitBackground()
    }

    /// Pushed or modal detail screen chrome with an inline title.
    func hunterDetailScreen(title: String = "", subtitle: String? = nil) -> some View {
        navigationTitle(title)
            .modifier(OptionalNavigationSubtitle(subtitle: subtitle))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.visible, for: .navigationBar)
            .shadowFitBackground()
    }
}
