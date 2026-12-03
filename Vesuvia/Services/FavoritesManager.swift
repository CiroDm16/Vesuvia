import Foundation
import Observation
import SwiftUI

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
