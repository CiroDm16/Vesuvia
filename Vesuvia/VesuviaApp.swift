import SwiftUI

@main
struct VesuviaApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(FavoritesManager.shared)
        }
    }
}
