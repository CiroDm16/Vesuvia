import SwiftUI

struct FavoritesRow: View {
    let favorites: [FavoriteRoute]
    let onSelect: (FavoriteRoute) -> Void
    let onDelete: (FavoriteRoute) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(favorites) { fav in
                    Button {
                        onSelect(fav)
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "star.fill")
                                .font(.caption2)
                                .foregroundStyle(.yellow)
                            Text(fav.fromName).lineLimit(1)
                            Image(systemName: "arrow.right")
                                .font(.caption2)
                                .foregroundStyle(.red)
                            Text(fav.toName).lineLimit(1)
                        }
                        .font(.subheadline)
                        .padding(.horizontal, 14).padding(.vertical, 10)
                    }
                    .buttonStyle(.glass)
                    .contextMenu {
                        Button(role: .destructive) {
                            onDelete(fav)
                        } label: {
                            Label("Rimuovi dai preferiti", systemImage: "trash")
                        }
                    }
                }
            }
            .padding(.horizontal, 2)
            .padding(.vertical, 2)
        }
        .scrollClipDisabled()
    }
}
