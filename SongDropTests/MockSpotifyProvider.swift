import Foundation
@testable import SongDrop

final class MockSpotifyProvider: SpotifyProvider {
    var isAuthenticated: Bool = false

    var authenticateResult: Result<Void, Error> = .success(())
    var searchResult: Result<[SpotifyTrack], Error> = .success([])
    var playlistsResult: Result<[SpotifyPlaylist], Error> = .success([])
    var saveTrackResult: Result<Void, Error> = .success(())
    var addToPlaylistResult: Result<Void, Error> = .success(())
    var isTrackSavedResult: Result<Bool, Error> = .success(false)

    private(set) var authenticateCallCount = 0
    private(set) var disconnectCallCount = 0
    private(set) var lastSearchQuery: String?
    private(set) var lastSavedTrackId: String?
    private(set) var lastAddedPlaylistId: String?
    private(set) var lastAddedTrackUri: String?
    private(set) var lastCheckedTrackId: String?

    func authenticate() async throws {
        authenticateCallCount += 1
        try authenticateResult.get()
        isAuthenticated = true
    }

    func disconnect() {
        disconnectCallCount += 1
        isAuthenticated = false
    }

    func searchTrack(query: String) async throws -> [SpotifyTrack] {
        lastSearchQuery = query
        return try searchResult.get()
    }

    func getCurrentUser() async throws -> SpotifyUser {
        SpotifyUser(id: "mock-user", displayName: "Mock User", email: "mock@test.com")
    }

    func getPlaylists() async throws -> [SpotifyPlaylist] {
        try playlistsResult.get()
    }

    func saveTrack(id: String) async throws {
        lastSavedTrackId = id
        try saveTrackResult.get()
    }

    func addTrackToPlaylist(playlistId: String, trackUri: String) async throws {
        lastAddedPlaylistId = playlistId
        lastAddedTrackUri = trackUri
        try addToPlaylistResult.get()
    }

    func checkIfTrackSaved(trackId: String) async throws -> Bool {
        lastCheckedTrackId = trackId
        return try isTrackSavedResult.get()
    }
}
