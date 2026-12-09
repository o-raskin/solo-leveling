import Foundation
import SwiftData

struct CardioActivityDefinition: Identifiable {
    let id: String
    let title: String
    let icon: String

    static let standard: [CardioActivityDefinition] = [
        CardioActivityDefinition(id: "running", title: "Running", icon: "figure.run"),
        CardioActivityDefinition(id: "treadmill", title: "Treadmill", icon: "figure.run"),
        CardioActivityDefinition(id: "cycling", title: "Cycling", icon: "bicycle"),
        CardioActivityDefinition(id: "elliptical", title: "Elliptical", icon: "figure.elliptical"),
        CardioActivityDefinition(id: "walking", title: "Walking", icon: "figure.walk"),
        CardioActivityDefinition(id: "hiking", title: "Hiking", icon: "figure.hiking"),
        CardioActivityDefinition(id: "custom", title: "Custom", icon: "heart.fill"),
    ]

    static func definition(for type: String) -> CardioActivityDefinition {
        let normalized = type.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return standard.first { $0.id == normalized }
            ?? CardioActivityDefinition(id: normalized, title: type.capitalized, icon: "heart.fill")
    }

    var requiresDistance: Bool {
        ["running", "treadmill", "cycling", "walking", "hiking"].contains(id)
    }

    var supportsHeartRate: Bool {
        id != "hiking"
    }

    var supportsAscent: Bool {
        id == "hiking"
    }

    var supportsIncline: Bool {
        id == "treadmill"
    }
}

struct CardioActivityProgressEntry: Identifiable {
    let definition: CardioActivityDefinition
    let progress: CardioProgress?

    var id: String {
        definition.id
    }
}
