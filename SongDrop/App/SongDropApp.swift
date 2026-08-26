import SwiftUI

@main
struct SongDropApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .onOpenURL { url in
                    NotificationCenter.default.post(
                        name: .spotifyOAuthCallback,
                        object: url
                    )
                }
        }
    }
}

extension Notification.Name {
    static let spotifyOAuthCallback = Notification.Name("spotifyOAuthCallback")
}
