import Foundation
import AuthenticationServices
import CryptoKit

enum SpotifyError: Error, LocalizedError {
    case notAuthenticated
    case invalidURL
    case noCallback
    case noAuthorizationCode
    case tokenExchangeFailed
    case tokenRefreshFailed
    case invalidResponse
    case apiError(statusCode: Int)

    var errorDescription: String? {
        switch self {
        case .notAuthenticated:
            return "Not authenticated with Spotify."
        case .invalidURL:
            return "Invalid URL."
        case .noCallback:
            return "No callback received from Spotify."
        case .noAuthorizationCode:
            return "No authorization code received."
        case .tokenExchangeFailed:
            return "Failed to exchange authorization code."
        case .tokenRefreshFailed:
            return "Failed to refresh access token. Please reconnect Spotify."
        case .invalidResponse:
            return "Invalid response from Spotify."
        case .apiError(let statusCode):
            return "Spotify API error (HTTP \(statusCode))."
        }
    }
}

final class SpotifyService: SpotifyProvider {

    private let keychainService: KeychainServiceProtocol
    private var activeSession: ASWebAuthenticationSession?
    private var refreshTask: Task<SpotifyTokens, Error>?

    init(keychainService: KeychainServiceProtocol = KeychainService()) {
        self.keychainService = keychainService
    }

    // MARK: - Auth State

    var isAuthenticated: Bool {
        (try? loadTokens()) != nil
    }

    // MARK: - OAuth PKCE

    func authenticate() async throws {
        let verifier = Self.generateCodeVerifier()
        let challenge = Self.generateCodeChallenge(from: verifier)

        var components = URLComponents(string: SpotifyConfig.authorizeURL)!
        components.queryItems = [
            URLQueryItem(name: "client_id", value: SpotifyConfig.clientID),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "redirect_uri", value: SpotifyConfig.redirectURI),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "code_challenge", value: challenge),
            URLQueryItem(name: "scope", value: SpotifyConfig.scopes)
        ]

        guard let authorizeURL = components.url else {
            throw SpotifyError.invalidURL
        }

        let callbackURL: URL = try await withCheckedThrowingContinuation { continuation in
            let session = ASWebAuthenticationSession(
                url: authorizeURL,
                callbackURLScheme: SpotifyConfig.callbackScheme
            ) { url, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                guard let url else {
                    continuation.resume(throwing: SpotifyError.noCallback)
                    return
                }
                continuation.resume(returning: url)
            }

            session.prefersEphemeralWebBrowserSession = true
            session.presentationContextProvider = AuthContextProvider()

            self.activeSession = session
            session.start()
        }

        self.activeSession = nil

        guard let code = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false)?
            .queryItems?.first(where: { $0.name == "code" })?.value else {
            throw SpotifyError.noAuthorizationCode
        }

        let tokens = try await exchangeCode(code: code, verifier: verifier)
        try storeTokens(tokens)
    }

    func disconnect() {
        try? keychainService.delete(key: SpotifyConfig.tokenKey)
        refreshTask = nil
    }

    // MARK: - API Calls

    func searchTrack(query: String) async throws -> [SpotifyTrack] {
        var components = URLComponents(string: "\(SpotifyConfig.apiBaseURL)/search")!
        components.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "type", value: "track"),
            URLQueryItem(name: "limit", value: "10")
        ]

        let data = try await performRequest(url: components.url!)
        let response = try JSONDecoder().decode(SearchResponse.self, from: data)
        return response.tracks?.items.map { item in
            SpotifyTrack(
                id: item.id,
                name: item.name,
                artistName: item.artists.first?.name ?? "Unknown Artist",
                albumName: item.album.name,
                artworkURL: item.album.images.first?.url,
                durationMs: item.durationMs,
                uri: item.uri
            )
        } ?? []
    }

    func getCurrentUser() async throws -> SpotifyUser {
        let data = try await performRequest(url: URL(string: "\(SpotifyConfig.apiBaseURL)/me")!)
        let response = try JSONDecoder().decode(UserResponse.self, from: data)
        return SpotifyUser(
            id: response.id,
            displayName: response.displayName ?? "Spotify User",
            email: response.email
        )
    }

    func getPlaylists() async throws -> [SpotifyPlaylist] {
        var allPlaylists: [SpotifyPlaylist] = []
        var url: URL? = URL(string: "\(SpotifyConfig.apiBaseURL)/me/playlists?limit=50")!

        while let currentURL = url {
            let data = try await performRequest(url: currentURL)
            let response = try JSONDecoder().decode(PlaylistsResponse.self, from: data)
            allPlaylists.append(contentsOf: response.items.map { item in
                SpotifyPlaylist(
                    id: item.id,
                    name: item.name,
                    imageURL: item.images.first?.url,
                    trackCount: item.tracks.total,
                    ownerName: item.owner.displayName ?? "Unknown",
                    isPublic: item.isPublic ?? true,
                    isCollaborative: item.collaborative
                )
            })
            url = response.next.flatMap { URL(string: $0) }
        }

        return allPlaylists
    }

    func saveTrack(id: String) async throws {
        var request = URLRequest(url: URL(string: "\(SpotifyConfig.apiBaseURL)/me/tracks?ids=\(id)")!)
        request.httpMethod = "PUT"
        _ = try await performRequest(request: request)
    }

    func addTrackToPlaylist(playlistId: String, trackUri: String) async throws {
        var request = URLRequest(url: URL(string: "\(SpotifyConfig.apiBaseURL)/playlists/\(playlistId)/tracks")!)
        request.httpMethod = "POST"
        request.httpBody = try JSONEncoder().encode(["uris": [trackUri]])
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        _ = try await performRequest(request: request)
    }

    func checkIfTrackSaved(trackId: String) async throws -> Bool {
        let data = try await performRequest(url: URL(string: "\(SpotifyConfig.apiBaseURL)/me/tracks/contains?ids=\(trackId)")!)
        let result = try JSONDecoder().decode([Bool].self, from: data)
        return result.first ?? false
    }

    // MARK: - Private Networking

    private func performRequest(url: URL) async throws -> Data {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        return try await performRequest(request: request)
    }

    private func performRequest(request: URLRequest) async throws -> Data {
        var tokens = try loadTokens()

        if tokens.isExpired {
            tokens = try await refreshAccessToken()
        }

        var mutableRequest = request
        mutableRequest.setValue("Bearer \(tokens.accessToken)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await URLSession.shared.data(for: mutableRequest)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw SpotifyError.invalidResponse
        }

        switch httpResponse.statusCode {
        case 200...299:
            return data
        case 401:
            let newTokens = try await refreshAccessToken()
            mutableRequest.setValue("Bearer \(newTokens.accessToken)", forHTTPHeaderField: "Authorization")
            let (retryData, retryResponse) = try await URLSession.shared.data(for: mutableRequest)
            guard let retryHttp = retryResponse as? HTTPURLResponse,
                  (200...299).contains(retryHttp.statusCode) else {
                throw SpotifyError.apiError(statusCode: (retryResponse as? HTTPURLResponse)?.statusCode ?? 0)
            }
            return retryData
        default:
            throw SpotifyError.apiError(statusCode: httpResponse.statusCode)
        }
    }

    // MARK: - Token Exchange & Refresh

    private func exchangeCode(code: String, verifier: String) async throws -> SpotifyTokens {
        var request = URLRequest(url: URL(string: SpotifyConfig.tokenURL)!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        let body = [
            "grant_type": "authorization_code",
            "code": code,
            "redirect_uri": SpotifyConfig.redirectURI,
            "client_id": SpotifyConfig.clientID,
            "code_verifier": verifier
        ].map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? $0.value)" }
         .joined(separator: "&")
        request.httpBody = body.data(using: .utf8)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw SpotifyError.tokenExchangeFailed
        }

        let tokenResponse = try JSONDecoder().decode(TokenResponse.self, from: data)
        let expiresAt = Date().addingTimeInterval(TimeInterval(tokenResponse.expiresIn - 60))

        return SpotifyTokens(
            accessToken: tokenResponse.accessToken,
            refreshToken: tokenResponse.refreshToken ?? "",
            expiresAt: expiresAt
        )
    }

    func refreshAccessToken() async throws -> SpotifyTokens {
        if let existingTask = refreshTask {
            return try await existingTask.value
        }

        let task = Task<SpotifyTokens, Error> { [weak self] in
            guard let self else { throw SpotifyError.notAuthenticated }

            let tokens = try self.loadTokens()
            var request = URLRequest(url: URL(string: SpotifyConfig.tokenURL)!)
            request.httpMethod = "POST"
            request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

            let body = [
                "grant_type": "refresh_token",
                "refresh_token": tokens.refreshToken,
                "client_id": SpotifyConfig.clientID
            ].map { "\($0.key)=\($0.value)" }
             .joined(separator: "&")
            request.httpBody = body.data(using: .utf8)

            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                throw SpotifyError.tokenRefreshFailed
            }

            let tokenResponse = try JSONDecoder().decode(TokenResponse.self, from: data)
            let expiresAt = Date().addingTimeInterval(TimeInterval(tokenResponse.expiresIn - 60))

            let newTokens = SpotifyTokens(
                accessToken: tokenResponse.accessToken,
                refreshToken: tokenResponse.refreshToken ?? tokens.refreshToken,
                expiresAt: expiresAt
            )

            try self.storeTokens(newTokens)
            return newTokens
        }

        refreshTask = task

        do {
            let result = try await task.value
            refreshTask = nil
            return result
        } catch {
            refreshTask = nil
            throw error
        }
    }

    // MARK: - Token Storage

    private func storeTokens(_ tokens: SpotifyTokens) throws {
        let data = try JSONEncoder().encode(tokens)
        try keychainService.save(key: SpotifyConfig.tokenKey, data: data)
    }

    private func loadTokens() throws -> SpotifyTokens {
        let data = try keychainService.load(key: SpotifyConfig.tokenKey)
        return try JSONDecoder().decode(SpotifyTokens.self, from: data)
    }

    // MARK: - PKCE Helpers

    static func generateCodeVerifier() -> String {
        var buffer = [UInt8](repeating: 0, count: 32)
        _ = SecRandomCopyBytes(kSecRandomDefault, 32, &buffer)
        return Data(buffer).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    static func generateCodeChallenge(from verifier: String) -> String {
        let data = Data(verifier.utf8)
        let hash = SHA256.hash(data: data)
        return Data(hash).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}

// MARK: - Presentation Context

private class AuthContextProvider: NSObject, ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow } ?? UIWindow()
    }
}

// MARK: - API Response Types

private struct SearchResponse: Decodable {
    let tracks: TrackSearchResponse?
}

private struct TrackSearchResponse: Decodable {
    let items: [TrackItem]
}

private struct TrackItem: Decodable {
    let id: String
    let name: String
    let artists: [ArtistItem]
    let album: AlbumItem
    let durationMs: Int
    let uri: String

    enum CodingKeys: String, CodingKey {
        case id, name, artists, album, uri
        case durationMs = "duration_ms"
    }
}

private struct ArtistItem: Decodable {
    let name: String
}

private struct AlbumItem: Decodable {
    let name: String
    let images: [ImageItem]
}

private struct ImageItem: Decodable {
    let url: URL
}

private struct PlaylistsResponse: Decodable {
    let items: [PlaylistItem]
    let next: String?
}

private struct PlaylistItem: Decodable {
    let id: String
    let name: String
    let images: [ImageItem]
    let tracks: TracksReference
    let owner: OwnerItem
    let isPublic: Bool?
    let collaborative: Bool

    enum CodingKeys: String, CodingKey {
        case id, name, images, tracks, owner, collaborative
        case isPublic = "public"
    }
}

private struct TracksReference: Decodable {
    let total: Int
}

private struct OwnerItem: Decodable {
    let displayName: String?

    enum CodingKeys: String, CodingKey {
        case displayName = "display_name"
    }
}

private struct UserResponse: Decodable {
    let id: String
    let displayName: String?
    let email: String?

    enum CodingKeys: String, CodingKey {
        case id
        case displayName = "display_name"
        case email
    }
}

private struct TokenResponse: Decodable {
    let accessToken: String
    let refreshToken: String?
    let expiresIn: Int

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case refreshToken = "refresh_token"
        case expiresIn = "expires_in"
    }
}
