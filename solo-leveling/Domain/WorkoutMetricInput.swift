import Foundation

enum WorkoutMetricInput {
    static func weight(_ text: String) -> Double? {
        let input = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let weight = Double(input.replacingOccurrences(of: ",", with: ".")),
              weight >= 0, weight < Double(Int.max) else { return nil }
        return weight
    }

    static func count(_ text: String) -> Int? {
        let input = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let count = Int(input), (1 ... Int(Int32.max)).contains(count) else { return nil }
        return count
    }
}
