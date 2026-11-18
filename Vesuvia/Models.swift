import Foundation

struct Stop: Identifiable, Hashable {
    let id: String
    let name: String
}

struct Route {
    let id: String
    let agencyId: String
    let shortName: String
    let longName: String
    let type: Int
}

struct CalendarService {
    let serviceId: String
    let startDate: String
    let endDate: String
    let days: [Bool]
}

struct CalendarDate {
    let serviceId: String
    let date: String
    let exceptionType: Int
}

struct StopTime {
    let tripId: String
    let stopId: String
    let arrival: String
    let departure: String
    let stopSequence: Int
}

struct Trip {
    let id: String
    let routeId: String
    let serviceId: String
    let headsign: String
    let stopTimes: [StopTime]
}

struct LegStop: Identifiable {
    let id: String        // "stopId_index"
    let stopId: String
    let stopName: String
    let arrival: String
    let departure: String
}

// una tratta (una corsa). Un viaggio diretto ha 1 leg,
// un viaggio con cambio ne ha 2.
struct TripLeg: Identifiable {
    let id: String        // tripId
    let headsign: String
    let fromStop: Stop
    let toStop: Stop
    let departureTime: String
    let arrivalTime: String
    let stops: [LegStop]
}

struct DepartureResult: Identifiable {
    let id: String
    let departureTime: String
    let arrivalTime: String
    let departureMinutes: Int
    let headsign: String
    let legs: [TripLeg]

    var isTransfer: Bool { legs.count > 1 }
    var transferCount: Int { max(0, legs.count - 1) }
}
