import Foundation
import Observation
import SwiftUI

struct FavoriteRoute: Codable, Identifiable, Hashable {
    let id: UUID
    let fromId: String
    let fromName: String
    let toId: String
    let toName: String
    let createdAt: Date

    var from: Stop { Stop(id: fromId, name: fromName) }
    var to:   Stop { Stop(id: toId,   name: toName)   }

    init(from: Stop, to: Stop) {
        self.id = UUID()
        self.fromId = from.id
        self.fromName = from.name
        self.toId = to.id
        self.toName = to.name
        self.createdAt = .now
    }
}

@Observable
final class FavoritesManager {
    static let shared = FavoritesManager()

    private(set) var favorites: [FavoriteRoute] = []
    private let storeKey = "favorites.v1"

    private init() { load() }

    // MARK: Query
    func contains(from: Stop?, to: Stop?) -> Bool {
        guard let f = from, let t = to else { return false }
        return favorites.contains { $0.fromId == f.id && $0.toId == t.id }
    }

    // MARK: Mutations
    @discardableResult
    func toggle(from: Stop?, to: Stop?) -> Bool {
        guard let f = from, let t = to, f.id != t.id else { return false }
        if let idx = favorites.firstIndex(where: { $0.fromId == f.id && $0.toId == t.id }) {
            favorites.remove(at: idx)
            save(); return false
        } else {
            favorites.insert(FavoriteRoute(from: f, to: t), at: 0)
            save(); return true
        }
    }

    func remove(_ fav: FavoriteRoute) {
        favorites.removeAll { $0.id == fav.id }
        save()
    }

    func move(fromOffsets: IndexSet, toOffset: Int) {
        favorites.move(fromOffsets: fromOffsets, toOffset: toOffset)
        save()
    }

    // MARK: Persistence
    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storeKey),
              let decoded = try? JSONDecoder().decode([FavoriteRoute].self, from: data)
        else { return }
        favorites = decoded
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(favorites) else { return }
        UserDefaults.standard.set(data, forKey: storeKey)
    }
}
