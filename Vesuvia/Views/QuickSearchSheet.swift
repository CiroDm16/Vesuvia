import SwiftUI

struct QuickSearchSheet: View {
    @Bindable var viewModel: SearchViewModel
    @Environment(FavoritesManager.self) private var favManager
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var pickType: PickType?

    var body: some View {
        NavigationStack {
            ZStack {
                (scheme == .dark ? Color.black : Color(UIColor.systemGray6)).ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {
                        if !favManager.favorites.isEmpty {
                            FavoritesRow(
                                favorites: favManager.favorites,
                                onSelect: { fav in
                                    viewModel.applyFavorite(fav)
                                    dismiss()
                                },
                                onDelete: { fav in
                                    withAnimation(.bouncy) { favManager.remove(fav) }
                                }
                            )
                        }

                        SearchForm(
                            fromStop: $viewModel.fromStop,
                            toStop: $viewModel.toStop,
                            date: $viewModel.date,
                            time: $viewModel.time,
                            onPick: { pickType = $0 },
                            isFavorite: favManager.contains(from: viewModel.fromStop, to: viewModel.toStop),
                            onToggleFavorite: {
                                withAnimation(.bouncy) {
                                    _ = favManager.toggle(from: viewModel.fromStop, to: viewModel.toStop)
                                }
                            }
                        )

                        Button {
                            viewModel.search()
                            dismiss()
                        } label: {
                            Label("Cerca", systemImage: "magnifyingglass")
                                .font(.headline).frame(maxWidth: .infinity).padding()
                        }
                        .buttonStyle(.glassProminent)
                        .tint(.red)
                        .disabled(!viewModel.canSearch)
                    }
                    .padding()
                }
            }
            .navigationTitle("Modifica ricerca")
            .tint(.red)
            .sheet(item: $pickType) { type in
                StopPickerView(stops: viewModel.stops) { stop in
                    if type == .from { viewModel.fromStop = stop } else { viewModel.toStop = stop }
                }
            }
        }
    }
}
