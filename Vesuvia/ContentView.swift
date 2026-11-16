import SwiftUI

enum PickType: Identifiable { case from, to; var id: Self { self } }

struct ContentView: View {
    @Environment(\.colorScheme) private var scheme
    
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

    var body: some View {
        NavigationStack {
            ZStack {
                // 👈 SFONDO GRIGIO CHIARO IN LIGHT MODE, NERO IN DARK MODE
                (scheme == .dark ? Color.black : Color(UIColor.systemGray6))
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 20) {
                        SearchForm(fromStop: $fromStop, toStop: $toStop, date: $date, time: $time) { pickType = $0 }
                        
                        Button { cerca() } label: {
                            Label("Cerca", systemImage: "magnifyingglass")
                                .font(.headline).frame(maxWidth: .infinity).padding()
                        }
                        .buttonStyle(.glassProminent)
                        .tint(.red) // 👈 Bottone Cerca Rosso
                        .disabled(fromStop == nil || toStop == nil || loading)
                        
                        risultatiView
                    }
                    .padding().padding(.bottom, 80)
                }
                .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y > 100 } action: { _, s in
                    withAnimation(.easeInOut(duration: 0.2)) { mostraChip = s && !risultati.isEmpty && !loading }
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
            .tint(.red) // 👈 Rende rossi gli accenti di sistema
            .sheet(item: $pickType) { type in
                StopPickerView(stops: GTFSLoader.shared.stops) { stop in
                    if type == .from { fromStop = stop } else { toStop = stop }
                }
            }
            .sheet(isPresented: $quickSearch) {
                QuickSearchSheet(fromStop: $fromStop, toStop: $toStop, date: $date, time: $time, stops: GTFSLoader.shared.stops, onSearch: cerca)
                    .presentationDetents([.medium, .large])
            }
            .task {
                do { try GTFSLoader.shared.loadAll(); loading = false }
                catch { errore = error.localizedDescription; loading = false }
            }
        }
    }

    @ViewBuilder
    private var risultatiView: some View {
        if let e = errore { Text(e).foregroundStyle(.red).padding() }
        else if loading { ProgressView("Caricamento…").padding() }
        else if risultati.isEmpty { Text("Nessuna corsa trovata.").foregroundStyle(.secondary).padding() }
        else {
            VStack(spacing: 16) { // Spazio tra le bolle
                Text("\(risultati.count) corse trovate")
                    .font(.subheadline).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                
                ForEach(risultati.prefix(mostraTutti ? 60 : 5)) { DepartureRow(result: $0) }
                
                if !mostraTutti && risultati.count > 5 {
                    Button { withAnimation { mostraTutti = true } } label: {
                        Label("Mostra tutti (\(min(risultati.count, 60)))", systemImage: "chevron.down")
                            .font(.subheadline.weight(.medium)).frame(maxWidth: .infinity).padding()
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
        risultati = TripFinder.cerca(from: f, to: t, data: date, oraMin: (c.hour ?? 0) * 60 + (c.minute ?? 0))
    }
}

// MARK: - Componenti

struct SearchForm: View {
    @Binding var fromStop: Stop?
    @Binding var toStop: Stop?
    @Binding var date: Date
    @Binding var time: Date
    let onPick: (PickType) -> Void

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
                DatePicker("Giorno", selection: $date, displayedComponents: .date).datePickerStyle(.compact).labelsHidden().padding(10)
                DatePicker("Ora", selection: $time, displayedComponents: .hourAndMinute).datePickerStyle(.compact).labelsHidden().padding(10)
            }
        }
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
                Text(stop?.name ?? "Seleziona…").font(.body).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(10).frame(maxWidth: .infinity)
        }.buttonStyle(.glass)
    }
}

struct DepartureRow: View {
    let result: DepartureResult
    
    var body: some View {
        VStack(spacing: 12) {
            // 1. Direzione
            Text(result.headsign.isEmpty ? "Circumvesuviana" : result.headsign)
                .font(.title3.bold())
                .foregroundStyle(.red) // 👈 Direzione Rossa
                .multilineTextAlignment(.center)
            
            // 2. Orari
            HStack(spacing: 12) {
                Text(String(result.departureTime.prefix(5)))
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                
                Image(systemName: "arrow.right")
                    .font(.title2)
                    .foregroundStyle(.red) // 👈 Freccia Rossa
                    .padding(.horizontal, 4)
                
                Text(String(result.arrivalTime.prefix(5)))
                    .font(.system(size: 40, weight: .bold, design: .rounded))
            }
            
            // 3. Minuti
            Text("\(calcolaDurata()) min")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.gray.opacity(0.15))
                .clipShape(Capsule())
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .padding(.horizontal, 16)
        // 👈 EFFETTO VERA BOLLA D'ACQUA
        .glassEffect(in: .rect(cornerRadius: 40)) // Curvatura molto accentuata
        .overlay {
            // Riflesso di luce sull'acqua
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
        .shadow(color: .black.opacity(0.08), radius: 10, x: 0, y: 8) // Ombra morbida
    }
    
    private func calcolaDurata() -> Int {
        let p = result.departureTime.split(separator: ":").compactMap { Int($0) }
        let a = result.arrivalTime.split(separator: ":").compactMap { Int($0) }
        guard p.count >= 2, a.count >= 2 else { return 0 }
        let d = (a[0] * 60 + a[1]) - (p[0] * 60 + p[1])
        return d < 0 ? d + 1440 : d
    }
}

struct QuickSearchSheet: View {
    @Binding var fromStop: Stop?
    @Binding var toStop: Stop?
    @Binding var date: Date
    @Binding var time: Date
    let stops: [Stop]
    let onSearch: () -> Void
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var pickType: PickType?
    
    var body: some View {
        NavigationStack {
            ZStack {
                (scheme == .dark ? Color.black : Color(UIColor.systemGray6)).ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 20) {
                        SearchForm(fromStop: $fromStop, toStop: $toStop, date: $date, time: $time) { pickType = $0 }
                        Button { dismiss(); DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { onSearch() } } label: {
                            Label("Cerca", systemImage: "magnifyingglass")
                                .font(.headline).frame(maxWidth: .infinity).padding()
                        }
                        .buttonStyle(.glassProminent)
                        .tint(.red) // 👈 Bottone Cerca Rosso anche qui
                        .disabled(fromStop == nil || toStop == nil)
                    }.padding()
                }
            }
            .navigationTitle("Modifica ricerca")
            .tint(.red) // 👈 Accenti rossi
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
        let tokens = query.lowercased().replacingOccurrences(of: ".", with: "").split(separator: " ").map(String.init)
        return stops.filter { s in
            let n = s.name.lowercased().replacingOccurrences(of: ".", with: "")
            return tokens.allSatisfy { n.contains($0) }
        }
    }
    
    var body: some View {
        NavigationStack {
            List(filtered) { stop in
                Button(stop.name) { onSelect(stop); dismiss() }
                    .foregroundStyle(.red) // 👈 TESTO DELLE FERMATE IN ROSSO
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
