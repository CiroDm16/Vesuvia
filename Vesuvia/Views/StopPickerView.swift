import SwiftUI

struct StopPickerView: View {
    let stops: [Stop]
    let onSelect: (Stop) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private var filtered: [Stop] {
        guard !query.isEmpty else { return stops }
        let tokens = query.lowercased().replacingOccurrences(of: ".", with: "")
            .split(separator: " ").map(String.init)
        return stops.filter { s in
            let n = s.name.lowercased().replacingOccurrences(of: ".", with: "")
            return tokens.allSatisfy { n.contains($0) }
        }
    }

    var body: some View {
        NavigationStack {
            List(filtered) { stop in
                Button(stop.name) { onSelect(stop); dismiss() }
                    .foregroundStyle(.red)
            }
            .searchable(text: $query, prompt: "Cerca fermata")
            .navigationTitle("Scegli fermata")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annulla") { dismiss() }
                }
            }
        }
    }
}
