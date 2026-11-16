import Foundation

enum TripFinder {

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

    static func cerca(from: Stop, to: Stop, data: Date, oraMin: Int) -> [DepartureResult] {
        let loader = GTFSLoader.shared
        return loader.trips.compactMap { trip -> DepartureResult? in
            guard attivo(trip.serviceId, data: data) else { return nil }

            var iFrom = -1, iTo = -1
            for (i, st) in trip.stopTimes.enumerated() {
                if st.stopId == from.id { iFrom = i }
                if st.stopId == to.id { iTo = i }
            }
            guard iFrom >= 0, iTo > iFrom else { return nil }

            let dep = trip.stopTimes[iFrom].departure
            let arr = trip.stopTimes[iTo].arrival
            let min = toMin(dep)
            guard min >= oraMin else { return nil }

            return DepartureResult(id: trip.id, departureTime: dep, arrivalTime: arr,
                                   departureMinutes: min, headsign: trip.headsign)
        }
        .sorted { $0.departureMinutes < $1.departureMinutes }
    }

    private static func toMin(_ t: String) -> Int {
        let p = t.split(separator: ":").compactMap { Int($0) }
        return p.count >= 2 ? p[0] * 60 + p[1] : 0
    }
}
