import SwiftUI

enum PickType: Identifiable { case from, to; var id: Self { self } }

struct ContentView: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(FavoritesManager.self) private var favManager

    @State private var fromStop: Stop?
    @State private var toStop: Stop?
    @State private var date = Date()
    @State private var time = Date()
    @State private var risultati: [DepartureResult] = []
    @State private var errore: String?
    @State private var loading = true
    @State private var mostraTutti = false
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
                        if !favManager.favorites.isEmpty && !loading {
                            FavoritesRow(
                                favorites: favManager.favorites,
                                onSelect: { fav in
                                    hapticTrigger &+= 1
                                    fromStop = fav.from
                                    toStop   = fav.to
                                    cerca()
                                },
                                onDelete: { fav in
                                    withAnimation(.bouncy) {
                                        favManager.remove(fav)
                                    }
                                }
                            )
                        }

                        SearchForm(
                            fromStop: $fromStop,
                            toStop: $toStop,
                            date: $date,
                            time: $time,
                            onPick: { pickType = $0 },
                            isFavorite: favManager.contains(from: fromStop, to: toStop),
                            onToggleFavorite: {
                                withAnimation(.bouncy) {
                                    favManager.toggle(from: fromStop, to: toStop)
                                }
                            }
                        )

                        Button { cerca() } label: {
                            Label("Cerca", systemImage: "magnifyingglass")
                                .font(.headline).frame(maxWidth: .infinity).padding()
                        }
                        .buttonStyle(.glassProminent)
                        .tint(.red)
                        .disabled(fromStop == nil || toStop == nil || loading)

                        risultatiView
                    }
                    .padding().padding(.bottom, 80)
                }
                .onScrollGeometryChange(for: Bool.self) {
                    $0.contentOffset.y > 100
                } action: { _, s in
                    withAnimation(.easeInOut(duration: 0.2)) {
                        mostraChip = s && !risultati.isEmpty && !loading
                    }
                }
                .overlay(alignment: .bottom) {
                    if mostraChip {
                        Button { quickSearch = true } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "magnifyingglass").font(.title3)
                                Text("\(fromStop?.name ?? "—") → \(toStop?.name ?? "—")")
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
            .navigationTitle("Vesuvia")
            .tint(.red)
            // 👇 feedback aptico quando tappi una riga
            .sensoryFeedback(.impact(weight: .medium), trigger: hapticTrigger)
            .sheet(item: $pickType) { type in
                StopPickerView(stops: GTFSLoader.shared.stops) { stop in
                    if type == .from { fromStop = stop } else { toStop = stop }
                }
            }
            .sheet(isPresented: $quickSearch) {
                QuickSearchSheet(fromStop: $fromStop, toStop: $toStop,
                                 date: $date, time: $time,
                                 stops: GTFSLoader.shared.stops,
                                 onSearch: cerca)
                    .presentationDetents([.medium, .large])
            }
            // 👇 sheet dettaglio corsa
            .sheet(item: $selectedResult) { result in
                TripDetailView(result: result)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
            .task {
                do { try GTFSLoader.shared.loadAll(); loading = false }
                catch { errore = error.localizedDescription; loading = false }
            }
        }
    }

    @ViewBuilder
    private var risultatiView: some View {
        if let e = errore {
            Text(e).foregroundStyle(.red).padding()
        } else if loading {
            ProgressView("Caricamento…").padding()
        } else if risultati.isEmpty {
            Text("Nessuna corsa trovata.").foregroundStyle(.secondary).padding()
        } else {
            VStack(spacing: 16) {
                Text("\(risultati.count) corse trovate")
                    .font(.subheadline).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                ForEach(risultati.prefix(mostraTutti ? 60 : 5)) { r in
                    Button {
                        hapticTrigger &+= 1          // 👈 aptico
                        selectedResult = r
                    } label: {
                        DepartureRow(result: r)
                            .contentShape(RoundedRectangle(cornerRadius: 40))
                    }
                    .buttonStyle(.plain)
                }

                if !mostraTutti && risultati.count > 5 {
                    Button { withAnimation { mostraTutti = true } } label: {
                        Label("Mostra tutti (\(min(risultati.count, 60)))",
                              systemImage: "chevron.down")
                            .font(.subheadline.weight(.medium))
                            .frame(maxWidth: .infinity).padding()
                    }
                    .buttonStyle(.glass).padding(.top, 8)
                }
            }.padding(.top)
        }
    }

    private func cerca() {
        guard let f = fromStop, let t = toStop else { errore = "Come hai fatto?"; return }
        guard f.id != t.id else { errore = "Sei già a destinazione. :)"; return }
        errore = nil; mostraTutti = false
        let c = Calendar.current.dateComponents([.hour, .minute], from: time)
        risultati = TripFinder.cerca(from: f, to: t, data: date,
                                     oraMin: (c.hour ?? 0) * 60 + (c.minute ?? 0))
    }
}

// MARK: - Componenti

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

struct DepartureRow: View {
    let result: DepartureResult

    private var firstHeadsign: String {
        if let h = result.legs.first?.headsign, !h.isEmpty { return h }
        return result.headsign.isEmpty ? "Circumvesuviana" : result.headsign
    }

    private var transferLabel: String {
        let n = result.transferCount
        let stop = result.legs.first?.toStop.name ?? ""
        return n == 1 ? "1 cambio a \(stop)" : "\(n) cambi · primo a \(stop)"
    }

    var body: some View {
        VStack(spacing: 12) {
            // 1. Direzione
            Text(firstHeadsign)
                .font(.title3.bold())
                .foregroundStyle(.red)
                .multilineTextAlignment(.center)

            // 👇 Badge cambio
            if result.isTransfer {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.triangle.swap").font(.caption)
                    Text(transferLabel).font(.caption.weight(.medium)).lineLimit(1)
                }
                .padding(.horizontal, 10).padding(.vertical, 5)
                .foregroundStyle(.orange)
                .background(Color.orange.opacity(0.15))
                .clipShape(Capsule())
            }

            // 2. Orari
            HStack(spacing: 12) {
                Text(String(result.departureTime.prefix(5)))
                    .font(.system(size: 40, weight: .bold, design: .rounded))

                Image(systemName: "arrow.right")
                    .font(.title2).foregroundStyle(.red)
                    .padding(.horizontal, 4)

                Text(String(result.arrivalTime.prefix(5)))
                    .font(.system(size: 40, weight: .bold, design: .rounded))
            }

            // 3. Durata + hint
            HStack(spacing: 10) {
                Text("\(TripFinder.duration(result)) min")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(Color.gray.opacity(0.15))
                    .clipShape(Capsule())

                Image(systemName: "info.circle")
                    .font(.caption).foregroundStyle(.secondary.opacity(0.6))
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24).padding(.horizontal, 16)
        .glassEffect(in: .rect(cornerRadius: 40))
        .overlay {
            RoundedRectangle(cornerRadius: 40)
                .stroke(
                    LinearGradient(
                        colors: [.white.opacity(0.7), .clear, .white.opacity(0.2)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.5
                )
        }
        .shadow(color: .black.opacity(0.08), radius: 10, x: 0, y: 8)
    }
}

// MARK: - DETTAGLIO CORSA

struct TripDetailView: View {
    let result: DepartureResult
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    private var totalDuration: Int { TripFinder.duration(result) }

    private func waitMinutes(between prev: TripLeg, and next: TripLeg) -> Int {
        let a = toMin(prev.arrivalTime)
        let d = toMin(next.departureTime)
        return d >= a ? d - a : d + 1440 - a
    }

    private func toMin(_ t: String) -> Int {
        let p = t.split(separator: ":").compactMap { Int($0) }
        return p.count >= 2 ? p[0] * 60 + p[1] : 0
    }

    var body: some View {
        NavigationStack {
            ZStack {
                (scheme == .dark ? Color.black : Color(UIColor.systemGray6))
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        summaryCard

                        ForEach(Array(result.legs.enumerated()), id: \.offset) { idx, leg in
                            if idx > 0 {
                                transferCard(from: result.legs[idx - 1], to: leg)
                            }
                            legCard(leg, index: idx, total: result.legs.count)
                        }
                    }
                    .padding()
                    .padding(.bottom, 24)
                }
            }
            .navigationTitle("Dettaglio corsa")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Chiudi") { dismiss() }
                }
            }
            .tint(.red)
        }
    }

    // MARK: Summary

    private var summaryCard: some View {
        VStack(spacing: 14) {
            HStack {
                timeBlock(label: "Partenza", time: result.departureTime)
                Spacer()
                VStack(spacing: 4) {
                    Image(systemName: "arrow.right").foregroundStyle(.red)
                    Text("\(totalDuration) min")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                timeBlock(label: "Arrivo", time: result.arrivalTime, trailing: true)
            }

            if result.isTransfer {
                Divider()
                HStack(spacing: 6) {
                    Image(systemName: "arrow.triangle.swap").foregroundStyle(.orange)
                    Text("\(result.transferCount) cambio\(result.transferCount > 1 ? "i" : "")")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.orange)
                    Spacer()
                }
            }
        }
        .padding(20)
        .glassEffect(in: .rect(cornerRadius: 28))
    }

    private func timeBlock(label: String, time: String, trailing: Bool = false) -> some View {
        VStack(alignment: trailing ? .trailing : .leading, spacing: 4) {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Text(String(time.prefix(5)))
                .font(.system(size: 32, weight: .bold, design: .rounded))
        }
    }

    // MARK: Transfer

    private func transferCard(from prev: TripLeg, to next: TripLeg) -> some View {
        VStack(spacing: 6) {
            Image(systemName: "arrow.down").foregroundStyle(.orange).font(.title3)
            Text("Cambio a \(prev.toStop.name)")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.orange)
                .multilineTextAlignment(.center)
            Text("Attesa \(waitMinutes(between: prev, and: next)) min")
                .font(.caption).foregroundStyle(.secondary)
            Image(systemName: "arrow.down").foregroundStyle(.orange).font(.title3)
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .glassEffect(in: .rect(cornerRadius: 20))
    }

    // MARK: Leg

    private func legCard(_ leg: TripLeg, index: Int, total: Int) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: "tram.fill").foregroundStyle(.red)
                Text(leg.headsign.isEmpty ? "Circumvesuviana" : leg.headsign)
                    .font(.headline).foregroundStyle(.red)
                    .lineLimit(1)
                Spacer()
                if total > 1 {
                    Text("Corsa \(index + 1)/\(total)")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }

            // Timeline fermate
            ZStack(alignment: .topLeading) {
                if leg.stops.count > 1 {
                    Rectangle()
                        .fill(Color.gray.opacity(0.3))
                        .frame(width: 2)
                        .frame(maxHeight: .infinity)
                        .padding(.vertical, 5)
                        .padding(.leading, 5)
                }

                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(leg.stops.enumerated()), id: \.offset) { i, stop in
                        stopRow(stop,
                                isFirst: i == 0,
                                isLast: i == leg.stops.count - 1)
                            .padding(.bottom, i < leg.stops.count - 1 ? 14 : 0)
                    }
                }
            }
        }
        .padding(16)
        .glassEffect(in: .rect(cornerRadius: 24))
    }

    private func stopRow(_ stop: LegStop, isFirst: Bool, isLast: Bool) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Circle()
                .fill(isFirst || isLast ? Color.red : Color(UIColor.systemBackground))
                .frame(width: 12, height: 12)
                .overlay(
                    Circle().stroke(isFirst || isLast ? Color.red : Color.gray.opacity(0.6),
                                    lineWidth: isFirst || isLast ? 0 : 2)
                )
                .padding(.top, 3)

            VStack(alignment: .leading, spacing: 2) {
                Text(stop.stopName)
                    .font(.subheadline.weight(isFirst || isLast ? .semibold : .regular))
                if isFirst {
                    Text("Partenza \(String(stop.departure.prefix(5)))")
                        .font(.caption.monospacedDigit()).foregroundStyle(.red)
                } else if isLast {
                    Text("Arrivo \(String(stop.arrival.prefix(5)))")
                        .font(.caption.monospacedDigit()).foregroundStyle(.red)
                } else {
                    Text(String(stop.arrival.prefix(5)))
                        .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                }
            }
            Spacer()
        }
    }
}

// MARK: - Quick Search

struct QuickSearchSheet: View {
    @Binding var fromStop: Stop?
    @Binding var toStop: Stop?
    @Binding var date: Date
    @Binding var time: Date
    let stops: [Stop]
    let onSearch: () -> Void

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
                                    fromStop = fav.from
                                    toStop   = fav.to
                                    dismiss()
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { onSearch() }
                                },
                                onDelete: { fav in
                                    withAnimation(.bouncy) { favManager.remove(fav) }
                                }
                            )
                        }

                        SearchForm(
                            fromStop: $fromStop,
                            toStop: $toStop,
                            date: $date,
                            time: $time,
                            onPick: { pickType = $0 },
                            isFavorite: favManager.contains(from: fromStop, to: toStop),
                            onToggleFavorite: {
                                withAnimation(.bouncy) {
                                    favManager.toggle(from: fromStop, to: toStop)
                                }
                            }
                        )
                        
                        Button {
                            dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { onSearch() }
                        } label: {
                            Label("Cerca", systemImage: "magnifyingglass")
                                .font(.headline).frame(maxWidth: .infinity).padding()
                        }
                        .buttonStyle(.glassProminent)
                        .tint(.red)
                        .disabled(fromStop == nil || toStop == nil)
                    }.padding()
                }
            }
            .navigationTitle("Modifica ricerca")
            .tint(.red)
            .sheet(item: $pickType) { type in
                StopPickerView(stops: stops) { stop in
                    if type == .from { fromStop = stop } else { toStop = stop }
                }
            }
        }
    }
}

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
