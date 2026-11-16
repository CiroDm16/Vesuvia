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
    let days: [Bool]   // [dom, lun, mar, mer, gio, ven, sab]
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

struct DepartureResult: Identifiable {
    let id: String          // tripId (univoco per corsa)
    let departureTime: String
    let arrivalTime: String
    let departureMinutes: Int
    let headsign: String
}
