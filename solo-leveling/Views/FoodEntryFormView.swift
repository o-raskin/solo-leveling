import SwiftUI
import SwiftData

struct FoodEntryFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var title = ""
    @State private var calories = 0
    @State private var protein = 0.0
    @State private var fat = 0.0
    @State private var carbs = 0.0

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && calories >= 0
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Meal") {
                    TextField("Title", text: $title)
                    Stepper("Calories: \(calories)", value: $calories, in: 0...5000, step: 25)
                }

                Section("Macros") {
                    macroField("Protein", value: $protein)
                    macroField("Fat", value: $fat)
                    macroField("Carbs", value: $carbs)
                }
            }
            .navigationTitle("Log Meal")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        HapticFeedback.strongImpact()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        HapticFeedback.strongImpact()
                        save()
                    }
                        .disabled(!canSave)
                }
            }
        }
    }

    private func macroField(_ title: String, value: Binding<Double>) -> some View {
        HStack {
            Text(title)
            Spacer()
            TextField("0", value: value, format: .number.precision(.fractionLength(0...1)))
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
            Text("g")
                .foregroundStyle(.secondary)
        }
    }

    private func save() {
        modelContext.insert(FoodEntry(title: title, calories: calories, protein: protein, fat: fat, carbs: carbs))
        dismiss()
    }
}
