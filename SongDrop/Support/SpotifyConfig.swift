import Foundation

enum SpotifyConfig {
    static let clientID = "34b402ffdf964048a84de0aeb5235766"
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
