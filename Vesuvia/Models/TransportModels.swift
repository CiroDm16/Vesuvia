import Foundation

struct Stop: Identifiable, Hashable {
    let id: String
    let name: String
}

struct Route: Hashable {
    let id: String
    let agencyId: String
    let shortName: String
    let longName: String
    let type: Int
}

struct CalendarService: Hashable {
    let serviceId: String
    let startDate: String
    let endDate: String
    let days: [Bool]
}

struct CalendarDate: Hashable {
    let serviceId: String
    let date: String
    let exceptionType: Int
}

struct StopTime: Hashable {
    let tripId: String
    let stopId: String
    let arrival: String
    let departure: String
    let stopSequence: Int
}

struct Trip: Hashable {
    let id: String
    let routeId: String
    let serviceId: String
    let headsign: String
    let stopTimes: [StopTime]
}

struct LegStop: Identifiable, Hashable {
    let id: String
    let stopId: String
    let stopName: String
    let arrival: String
    let departure: String
}

/// Una singola tratta (una corsa). Un viaggio diretto ha 1 leg, uno con cambio ne ha 2.
struct TripLeg: Identifiable, Hashable {
    let id: String
    let headsign: String
    let fromStop: Stop
    let toStop: Stop
    let departureTime: String
    let arrivalTime: String
    let stops: [LegStop]
}

struct DepartureResult: Identifiable, Hashable {
    let id: String
    let departureTime: String
    let arrivalTime: String
    let departureMinutes: Int
    let headsign: String
    let legs: [TripLeg]

    var isTransfer: Bool { legs.count > 1 }
    var transferCount: Int { max(0, legs.count - 1) }

    var displayHeadsign: String {
        if let first = legs.first?.headsign, !first.isEmpty {
            return first
        }
        return headsign.isEmpty ? "Circumvesuviana" : headsign
    }

    var transferLabel: String {
        let count = transferCount
        let stopName = legs.first?.toStop.name ?? ""
        if count == 1 {
            return String(localized: "1 cambio a \(stopName)")
        } else {
            return String(localized: "\(count) cambi · primo a \(stopName)")
        }
    }
}
