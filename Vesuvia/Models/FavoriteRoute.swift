import Foundation

struct FavoriteRoute: Codable, Identifiable, Hashable {
    let id: UUID
    let fromId: String
    let fromName: String
    let toId: String
    let toName: String
    let createdAt: Date

    var from: Stop { Stop(id: fromId, name: fromName) }
    var to: Stop { Stop(id: toId, name: toName) }

    init(from: Stop, to: Stop) {
        self.id = UUID()
        self.fromId = from.id
        self.fromName = from.name
        self.toId = to.id
        self.toName = to.name
        self.createdAt = .now
    }
}
