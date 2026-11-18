import Foundation

enum TripFinder {

    /// Finestra di attesa ammessa al cambio (minuti)
    private static let minTransferBuffer = 3
    private static let maxTransferBuffer = 60
    /// Tetto massimo durata prima tratta per non esplodere la ricerca
    private static let maxFirstLegDuration = 120

    static func attivo(_ serviceId: String, data: Date) -> Bool {
        let fmt = DateFormatter(); fmt.dateFormat = "yyyyMMdd"
        let day = fmt.string(from: data)

        if let exc = GTFSLoader.shared.calendarDates[serviceId],
           let found = exc.first(where: { $0.date == day }) {
            return found.exceptionType == 1
        }
        guard let cal = GTFSLoader.shared.calendars[serviceId],
              day >= cal.startDate, day <= cal.endDate else { return false }
        let idx = Calendar(identifier: .gregorian).component(.weekday, from: data) - 1
        return cal.days[idx]
    }

    // MARK: - Ricerca

    static func cerca(from: Stop, to: Stop, data: Date, oraMin: Int) -> [DepartureResult] {
        let loader = GTFSLoader.shared
        let stopsById = Dictionary(uniqueKeysWithValues: loader.stops.map { ($0.id, $0) })
        let activeTrips = loader.trips.filter { attivo($0.serviceId, data: data) }

        // ---- 1) Corse DIRETTE ----
        var direct: [DepartureResult] = []
        var directKeys = Set<String>()   // dedupe per orario

        for trip in activeTrips {
            guard let iFrom = trip.stopTimes.firstIndex(where: { $0.stopId == from.id }),
                  let iTo   = trip.stopTimes.firstIndex(where: { $0.stopId == to.id }),
                  iTo > iFrom else { continue }

            let depMin = toMin(trip.stopTimes[iFrom].departure)
            guard depMin >= oraMin else { continue }

            let leg = makeLeg(trip, iFrom, iTo, stopsById: stopsById)
            // dedupe: due corse diverse con stessi orari = stessa scelta per l'utente
            let key = "\(leg.departureTime)-\(leg.arrivalTime)"
            guard !directKeys.contains(key) else { continue }
            directKeys.insert(key)

            direct.append(DepartureResult(
                id: trip.id,
                departureTime: leg.departureTime,
                arrivalTime: leg.arrivalTime,
                departureMinutes: depMin,
                headsign: trip.headsign,
                legs: [leg]
            ))
        }

        // ⛔️ Se esiste anche una sola diretta → mostro SOLO quelle.
        //    I cambi non servono, quindi non li calcolo proprio.
        if !direct.isEmpty {
            return direct.sorted { $0.departureMinutes < $1.departureMinutes }
        }

        // ---- 2) Cambi (solo se non esiste nessuna diretta) ----
        // Indice inverso: per ogni fermata X, tutte le corse che la toccano
        // e poi proseguono verso la destinazione.
        var toIndex: [String: [(trip: Trip, iAtStop: Int, iAtTo: Int)]] = [:]
        for trip in activeTrips {
            guard let iTo = trip.stopTimes.firstIndex(where: { $0.stopId == to.id }) else { continue }
            for (i, st) in trip.stopTimes.enumerated() where i < iTo {
                toIndex[st.stopId, default: []].append((trip, i, iTo))
            }
        }

        var transfers: [DepartureResult] = []
        var transferKeys = Set<String>()  // dedupe per (partenza, arrivo)

        for trip1 in activeTrips {
            guard let iFrom = trip1.stopTimes.firstIndex(where: { $0.stopId == from.id }) else { continue }
            let depMin1 = toMin(trip1.stopTimes[iFrom].departure)
            guard depMin1 >= oraMin else { continue }

            for i in (iFrom + 1)..<trip1.stopTimes.count {
                let transferST = trip1.stopTimes[i]
                if transferST.stopId == to.id { continue }
                if transferST.stopId == from.id { continue }

                let arrMin1 = toMin(transferST.arrival)
                if arrMin1 - depMin1 > maxFirstLegDuration { break }

                guard let candidates = toIndex[transferST.stopId] else { continue }

                for cand in candidates {
                    let trip2 = cand.trip
                    if trip2.id == trip1.id { continue }

                    let depMin2 = toMin(trip2.stopTimes[cand.iAtStop].departure)
                    let buffer = depMin2 - arrMin1
                    guard buffer >= minTransferBuffer, buffer <= maxTransferBuffer else { continue }

                    let leg1 = makeLeg(trip1, iFrom, i, stopsById: stopsById)
                    let leg2 = makeLeg(trip2, cand.iAtStop, cand.iAtTo, stopsById: stopsById)

                    // dedupe: stesso orario di partenza e arrivo = stessa scelta
                    let key = "\(leg1.departureTime)-\(leg2.arrivalTime)"
                    guard !transferKeys.contains(key) else { continue }
                    transferKeys.insert(key)

                    transfers.append(DepartureResult(
                        id: "\(trip1.id)_\(transferST.stopId)_\(trip2.id)",
                        departureTime: leg1.departureTime,
                        arrivalTime: leg2.arrivalTime,
                        departureMinutes: depMin1,
                        headsign: "\(trip1.headsign) → \(trip2.headsign)",
                        legs: [leg1, leg2]
                    ))
                }
            }
        }

        return transfers.sorted {
            if $0.departureMinutes != $1.departureMinutes {
                return $0.departureMinutes < $1.departureMinutes
            }
            return duration($0) < duration($1)
        }
    }
    // MARK: - Helper

    private static func makeLeg(_ trip: Trip, _ fromIdx: Int, _ toIdx: Int,
                                stopsById: [String: Stop]) -> TripLeg {
        var stops: [LegStop] = []
        stops.reserveCapacity(toIdx - fromIdx + 1)
        for i in fromIdx...toIdx {
            let st = trip.stopTimes[i]
            let name = stopsById[st.stopId]?.name ?? st.stopId
            stops.append(LegStop(
                id: "\(st.stopId)_\(i)",
                stopId: st.stopId,
                stopName: name,
                arrival: st.arrival,
                departure: st.departure
            ))
        }
        let fromStop = stopsById[trip.stopTimes[fromIdx].stopId]
            ?? Stop(id: trip.stopTimes[fromIdx].stopId, name: trip.stopTimes[fromIdx].stopId)
        let toStop = stopsById[trip.stopTimes[toIdx].stopId]
            ?? Stop(id: trip.stopTimes[toIdx].stopId, name: trip.stopTimes[toIdx].stopId)

        return TripLeg(
            id: trip.id,
            headsign: trip.headsign,
            fromStop: fromStop,
            toStop: toStop,
            departureTime: trip.stopTimes[fromIdx].departure,
            arrivalTime: trip.stopTimes[toIdx].arrival,
            stops: stops
        )
    }

    static func duration(_ r: DepartureResult) -> Int {
        let a = toMin(r.arrivalTime)
        let d = toMin(r.departureTime)
        return a < d ? a + 1440 - d : a - d
    }

    private static func toMin(_ t: String) -> Int {
        let p = t.split(separator: ":").compactMap { Int($0) }
        return p.count >= 2 ? p[0] * 60 + p[1] : 0
    }
}
