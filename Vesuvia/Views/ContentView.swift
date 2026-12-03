import SwiftUI

enum PickType: Identifiable {
    case from, to
    var id: Self { self }
}

struct ContentView: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(FavoritesManager.self) private var favManager

    @State private var viewModel = SearchViewModel()
    @State private var mostraChip = false
    @State private var pickType: PickType?
    @State private var quickSearch = false
    @State private var selectedResult: DepartureResult?
    @State private var hapticTrigger = 0

    var body: some View {
        NavigationStack {
            ZStack {
                (scheme == .dark ? Color.black : Color(UIColor.systemGray6))
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {
                        if !favManager.favorites.isEmpty && !viewModel.isLoading {
                            FavoritesRow(
                                favorites: favManager.favorites,
                                onSelect: { fav in
                                    hapticTrigger &+= 1
                                    viewModel.applyFavorite(fav)
                                },
                                onDelete: { fav in
                                    withAnimation(.bouncy) {
                                        favManager.remove(fav)
                                    }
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
                        } label: {
                            Label("Cerca", systemImage: "magnifyingglass")
                                .font(.headline).frame(maxWidth: .infinity).padding()
                        }
                        .buttonStyle(.glassProminent)
                        .tint(.red)
                        .disabled(!viewModel.canSearch)

                        risultatiView
                    }
                    .padding().padding(.bottom, 80)
                }
                .onScrollGeometryChange(for: Bool.self) {
                    $0.contentOffset.y > 100
                } action: { _, s in
                    withAnimation(.easeInOut(duration: 0.2)) {
                        mostraChip = s && !viewModel.results.isEmpty && !viewModel.isLoading
                    }
                }
                .overlay(alignment: .bottom) {
                    if mostraChip {
                        Button { quickSearch = true } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "magnifyingglass").font(.title3)
                                Text("\(viewModel.fromStop?.name ?? "—") → \(viewModel.toStop?.name ?? "—")")
                                    .font(.title3).lineLimit(1)
                            }
                            .padding(.horizontal, 24).padding(.vertical, 16)
                            .glassEffect(in: .capsule)
                        }
                        .buttonStyle(.plain)
                        .padding(.bottom, 16)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        hapticTrigger &+= 1
                        withAnimation(.easeInOut) {
                            viewModel.errorMessage = nil
                            viewModel.results = []
                        }
                    } label: {
                        Image("treno")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 40, height: 34)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .glassEffect(in: .capsule)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Vesuvia")
                }
            }
            .tint(.red)
            .sensoryFeedback(.impact(weight: .medium), trigger: hapticTrigger)
            .sheet(item: $pickType) { type in
                StopPickerView(stops: viewModel.stops) { stop in
                    if type == .from { viewModel.fromStop = stop } else { viewModel.toStop = stop }
                }
            }
            .sheet(isPresented: $quickSearch) {
                QuickSearchSheet(viewModel: viewModel)
                    .presentationDetents([.medium, .large])
            }
            .sheet(item: $selectedResult) { result in
                TripDetailView(result: result)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
            .task {
                await viewModel.loadGTFSAndCheckUpdates()
            }
        }
    }

    @ViewBuilder
    private var risultatiView: some View {
        if let error = viewModel.errorMessage {
            Text(error).foregroundStyle(.red).padding()
        } else if viewModel.isLoading {
            ProgressView("Caricamento…").padding()
        } else if viewModel.results.isEmpty {
            Text("Nessuna corsa trovata.").foregroundStyle(.secondary).padding()
        } else {
            VStack(spacing: 16) {
                Text("\(viewModel.results.count) corse trovate")
                    .font(.subheadline).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                ForEach(viewModel.visibleResults) { r in
                    Button {
                        hapticTrigger &+= 1
                        selectedResult = r
                    } label: {
                        DepartureRow(result: r)
                            .contentShape(RoundedRectangle(cornerRadius: 40))
                    }
                    .buttonStyle(.plain)
                }

                if !viewModel.showAllResults && viewModel.results.count > 5 {
                    Button {
                        withAnimation { viewModel.showAllResults = true }
                    } label: {
                        Label("Mostra tutti (\(min(viewModel.results.count, 60)))",
                              systemImage: "chevron.down")
                            .font(.subheadline.weight(.medium))
                            .frame(maxWidth: .infinity).padding()
                    }
                    .buttonStyle(.glass).padding(.top, 8)
                }
            }
            .padding(.top)
        }
    }
}
