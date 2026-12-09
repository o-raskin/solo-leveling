import Foundation

/// Presentation helpers for plan weight strings such as "30", "20, 30, 30", "7x2" or "bodyweight".
enum WeightDisplay {
    static func text(_ rawText: String, unit: String = "kg") -> String {
        let trimmed = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return trimmed }
        if trimmed.range(of: #"^[0-9]+([.,][0-9]+)?(\s*,\s*[0-9]+([.,][0-9]+)?)*$"#, options: .regularExpression) != nil {
            return "\(trimmed) \(unit)"
        }
        return trimmed.prefix(1).uppercased() + trimmed.dropFirst()
    }

    /// Training volume (weight × reps): "3,276 kg", or tonnes from 10 t upward.
    static func volume(_ kilograms: Double) -> String {
        let value = max(kilograms, 0)
        if value >= 10_000 {
            return String(format: "%.1f t", value / 1000)
        }
        return "\(Int(value.rounded()).formatted()) kg"
    }
}
