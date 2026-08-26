import Foundation

protocol SpotifyProvider: AnyObject {
    var isAuthenticated: Bool { get }

    func authenticate() async throws
    func disconnect()

    func searchTrack(query: String) async throws -> [SpotifyTrack]
    func getCurrentUser() async throws -> SpotifyUser
    func getPlaylists() async throws -> [SpotifyPlaylist]
    func saveTrack(id: String) async throws
    func addTrackToPlaylist(playlistId: String, trackUri: String) async throws
    func checkIfTrackSaved(trackId: String) async throws -> Bool
}
