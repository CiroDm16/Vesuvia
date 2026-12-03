import SwiftUI

struct StopButton: View {
    let title: String
    let stop: Stop?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.caption).foregroundStyle(.secondary)
                Text(stop?.name ?? "Seleziona…")
                    .font(.body).lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(10).frame(maxWidth: .infinity)
        }.buttonStyle(.glass)
    }
}
