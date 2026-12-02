import Foundation

final class GTFSLoader {
    static let shared = GTFSLoader()

    // Rimuoviamo le altre compagnie e i bus
    private let excludedKeywords = [
        "cumana", "flegrea", "alifana", "bus", "autobus",
        "piedimonte", "benevento", "avellino", "anm",
        "circolare", "rfi", "metropolitana", "metro"
    ]

    private let folder: URL

    private(set) var stops: [Stop] = []
    private(set) var routes: [Route] = []
    private(set) var calendars: [String: CalendarService] = [:]
    private(set) var calendarDates: [String: [CalendarDate]] = [:]
    private(set) var trips: [Trip] = []

    private init() {
        guard let url = Bundle.main.url(forResource: "gtfs", withExtension: nil) else {
            fatalError("Cartella gtfs non trovata nel bundle.")
        }
        self.folder = url
    }

    func loadAll() throws {
        try loadStops()
        try loadRoutes()
        try loadCalendar()
        try loadCalendarDates()
        try loadTripsAndStopTimes()

        let used = Set(trips.flatMap { $0.stopTimes.map(\.stopId) })
        stops = stops.filter { used.contains($0.id) }.sorted { $0.name < $1.name }
    }

    private func readCSV(_ name: String) throws -> [[String: String]] {
        let url = folder.appendingPathComponent("\(name).txt")
        guard FileManager.default.fileExists(atPath: url.path) else { return [] }
        let lines = try String(contentsOf: url, encoding: .utf8)
            .components(separatedBy: .newlines).filter { !$0.isEmpty }
        guard let header = lines.first else { return [] }
        let keys = parseLine(header)
        return lines.dropFirst().compactMap { line in
            let vals = parseLine(line)
            guard vals.count == keys.count else { return nil }
            return Dictionary(uniqueKeysWithValues: zip(keys, vals))
        }
    }

    private func parseLine(_ line: String) -> [String] {
        var out: [String] = [], cur = "", quoted = false
        for c in line {
            if c == "\"" { quoted.toggle() }
            else if c == "," && !quoted { out.append(cur); cur = "" }
            else { cur.append(c) }
        }
        out.append(cur)
        return out
    }

    private func loadStops() throws {
        stops = try readCSV("stops").compactMap { row in
            guard let id = row["stop_id"], let name = row["stop_name"] else { return nil }
            return Stop(id: id, name: name)
        }
    }

    private func loadRoutes() throws {
        routes = try readCSV("routes").compactMap { row in
            guard let id = row["route_id"],
                  let agency = row["agency_id"],
                  let type = Int(row["route_type"] ?? ""),
                  type == 2 else { return nil }

            let name = ((row["route_short_name"] ?? "") + " " + (row["route_long_name"] ?? "")).lowercased()
            // Filtriamo SOLO le parole vietate, non più i capolinea
            guard !excludedKeywords.contains(where: name.contains) else { return nil }

            return Route(id: id, agencyId: agency,
                         shortName: row["route_short_name"] ?? "",
                         longName: row["route_long_name"] ?? "",
                         type: type)
        }
    }

    private func loadCalendar() throws {
        for row in try readCSV("calendar") {
            guard let sid = row["service_id"], let start = row["start_date"], let end = row["end_date"] else { continue }
            let days = ["sunday","monday","tuesday","wednesday","thursday","friday","saturday"]
                .map { row[$0] == "1" }
            calendars[sid] = CalendarService(serviceId: sid, startDate: start, endDate: end, days: days)
        }
    }

    private func loadCalendarDates() throws {
        for row in try readCSV("calendar_dates") {
            guard let sid = row["service_id"], let date = row["date"],
                  let type = Int(row["exception_type"] ?? "") else { continue }
            calendarDates[sid, default: []].append(CalendarDate(serviceId: sid, date: date, exceptionType: type))
        }
    }

    private func loadTripsAndStopTimes() throws {
        let validRoutes = Set(routes.map(\.id))

        var info: [String: (route: String, service: String, headsign: String)] = [:]
        for row in try readCSV("trips") {
            guard let tid = row["trip_id"], let rid = row["route_id"],
                  let sid = row["service_id"], validRoutes.contains(rid) else { continue }
            info[tid] = (rid, sid, row["trip_headsign"] ?? "")
        }

        var times: [String: [StopTime]] = [:]
        for row in try readCSV("stop_times") {
            guard let tid = row["trip_id"], info[tid] != nil,
                  let stopId = row["stop_id"],
                  let arr = row["arrival_time"], let dep = row["departure_time"],
                  let seq = Int(row["stop_sequence"] ?? "") else { continue }
            times[tid, default: []].append(StopTime(tripId: tid, stopId: stopId,
                                                    arrival: arr, departure: dep, stopSequence: seq))
        }

        trips = info.compactMap { (tid, i) in
            guard let st = times[tid] else { return nil }
            return Trip(id: tid, routeId: i.route, serviceId: i.service,
                        headsign: i.headsign, stopTimes: st.sorted { $0.stopSequence < $1.stopSequence })
        }
    }
}
