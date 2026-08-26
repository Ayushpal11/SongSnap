import Foundation

enum SpotifyConfig {
    static let clientID = "YOUR_SPOTIFY_CLIENT_ID"
    static let redirectURI = "songsnap://callback"
    static let callbackScheme = "songsnap"
    static let tokenURL = "https://accounts.spotify.com/api/token"
    static let authorizeURL = "https://accounts.spotify.com/authorize"
    static let apiBaseURL = "https://api.spotify.com/v1"
    static let tokenKey = "spotify_tokens"

    static let scopes = [
        "user-library-read",
        "user-library-modify",
        "playlist-read-private",
        "playlist-read-collaborative",
        "playlist-modify-public",
        "playlist-modify-private"
    ].joined(separator: " ")
}
