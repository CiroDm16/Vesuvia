import Foundation
import Observation

@MainActor
@Observable
final class SearchViewModel {
    var fromStop: Stop?
    var toStop: Stop?
    var date = Date()
    var time = Date()

    var results: [DepartureResult] = []
    var errorMessage: String?
    var isLoading = true
    var isUpdatingFeed = false
    var showAllResults = false

    var stops: [Stop] {
        GTFSLoader.shared.stops
    }

    var canSearch: Bool {
        fromStop != nil && toStop != nil && !isLoading
    }

    var canFavorite: Bool {
        guard let from = fromStop, let to = toStop else { return false }
        return from.id != to.id
    }

    var visibleResults: [DepartureResult] {
        Array(results.prefix(showAllResults ? 60 : 5))
    }

    func loadGTFSAndCheckUpdates() async {
        isLoading = true
        errorMessage = nil

        do {
            try await Task.detached(priority: .userInitiated) {
                try GTFSLoader.shared.loadAll()
            }.value
            isLoading = false
        } catch {
            errorMessage = error.localizedDescription
            isLoading = false
            return
        }

        // Controllo aggiornamenti remoto in background senza bloccare l'utente
        isUpdatingFeed = true
        let outcome = await GTFSUpdater.shared.checkAndUpdateIfNeeded()
        isUpdatingFeed = false

        if case .updated = outcome {
            do {
                try await Task.detached(priority: .utility) {
                    try GTFSLoader.shared.loadAll()
                }.value

                // Riallinea eventuali fermate già selezionate con gli oggetti aggiornati
                let updatedStopsById = Dictionary(uniqueKeysWithValues: GTFSLoader.shared.stops.map { ($0.id, $0) })
                if let currentFrom = fromStop {
                    fromStop = updatedStopsById[currentFrom.id]
                }
                if let currentTo = toStop {
                    toStop = updatedStopsById[currentTo.id]
                }
            } catch {
                // Mantiene il dataset già caricato in memoria in caso di errore di rilettura
            }
        }
    }

    func search() {
        guard let from = fromStop, let to = toStop else {
            errorMessage = String(localized: "Seleziona fermata di partenza e arrivo.")
            return
        }

        guard from.id != to.id else {
            errorMessage = String(localized: "Sei già a destinazione. :)")
            results = []
            return
        }

        errorMessage = nil
        showAllResults = false

        let components = Calendar.current.dateComponents([.hour, .minute], from: time)
        let minutesFromMidnight = (components.hour ?? 0) * 60 + (components.minute ?? 0)

        results = TripFinder.cerca(
            from: from,
            to: to,
            data: date,
            oraMin: minutesFromMidnight
        )
    }

    func swapStops() {
        swap(&fromStop, &toStop)
    }

    func applyFavorite(_ favorite: FavoriteRoute) {
        fromStop = favorite.from
        toStop = favorite.to
        search()
    }
}
