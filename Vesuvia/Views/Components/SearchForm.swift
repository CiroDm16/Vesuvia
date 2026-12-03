import SwiftUI

struct SearchForm: View {
    @Binding var fromStop: Stop?
    @Binding var toStop: Stop?
    @Binding var date: Date
    @Binding var time: Date
    let onPick: (PickType) -> Void
    let isFavorite: Bool
    let onToggleFavorite: () -> Void

    @State private var favHaptic = 0

    private var canFavorite: Bool {
        guard let f = fromStop, let t = toStop else { return false }
        return f.id != t.id
    }

    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 8) {
                StopButton(title: "Partenza", stop: fromStop) { onPick(.from) }
                Button { swap(&fromStop, &toStop) } label: {
                    Image(systemName: "arrow.left.arrow.right").font(.title3).padding(10)
                }.buttonStyle(.glass)
                StopButton(title: "Arrivo", stop: toStop) { onPick(.to) }
            }
            HStack(spacing: 16) {
                DatePicker("Giorno", selection: $date, displayedComponents: .date)
                    .datePickerStyle(.compact).labelsHidden().padding(10)
                DatePicker("Ora", selection: $time, displayedComponents: .hourAndMinute)
                    .datePickerStyle(.compact).labelsHidden().padding(10)

                Spacer(minLength: 4)

                if canFavorite {
                    Button {
                        favHaptic &+= 1
                        onToggleFavorite()
                    } label: {
                        Image(systemName: isFavorite ? "star.fill" : "star")
                            .font(.title3)
                            .foregroundStyle(isFavorite ? Color.yellow : Color.primary)
                            .contentTransition(.symbolEffect(.replace))
                            .padding(10)
                    }
                    .buttonStyle(.glass)
                    .accessibilityLabel(isFavorite ? "Rimuovi dai preferiti" : "Aggiungi ai preferiti")
                }
            }
        }
        .sensoryFeedback(.selection, trigger: favHaptic)
    }
}
