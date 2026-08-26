import Foundation

enum AuthState: Equatable {
    case unknown
    case loading
    case authenticated
    case unauthenticated
    case error(String)
}

enum SpotifyMatchState: Equatable {
    case idle
    case searching
    case matchFound(SpotifyTrack)
    case noMatch
    case error(String)
}

enum SaveState: Equatable {
    case idle
    case saving
    case saved
    case error(String)
}

@MainActor
final class SpotifyViewModel: ObservableObject {

    @Published private(set) var authState: AuthState = .unknown
    @Published private(set) var matchState: SpotifyMatchState = .idle
    @Published private(set) var saveState: SaveState = .idle
    @Published private(set) var playlists: [SpotifyPlaylist] = []
    @Published private(set) var isLoadingPlaylists = false
    @Published var showPlaylistPicker = false

    private let service: SpotifyProvider
    private var searchTask: Task<Void, Never>?

    init(service: SpotifyProvider = SpotifyService()) {
        self.service = service
    }

    var isAuthenticated: Bool {
        if case .authenticated = authState { return true }
        return false
    }

    var matchedTrack: SpotifyTrack? {
        if case .matchFound(let track) = matchState { return track }
        return nil
    }

    // MARK: - Authentication

    func checkAuthentication() async {
        if service.isAuthenticated {
            authState = .authenticated
        } else {
            authState = .unauthenticated
        }
    }

    func authenticate() async {
        authState = .loading
        do {
            try await service.authenticate()
            authState = .authenticated
        } catch is CancellationError {
            authState = .unauthenticated
        } catch {
            authState = .error(error.localizedDescription)
        }
    }

    func disconnect() {
        service.disconnect()
        authState = .unauthenticated
        matchState = .idle
        saveState = .idle
        playlists = []
    }

    // MARK: - Track Search

    func searchForTrack(song: Song) {
        guard case .authenticated = authState else { return }
        guard case .idle = matchState else { return }

        matchState = .searching
        searchTask?.cancel()

        searchTask = Task { [weak self] in
            guard let self else { return }
            do {
                let query = "\(song.title) \(song.artist)"
                let tracks = try await self.service.searchTrack(query: query)

                guard !Task.isCancelled else { return }

                if let bestMatch = SpotifyTrackMatcher.bestMatch(for: song, among: tracks) {
                    self.matchState = .matchFound(bestMatch)
                } else {
                    self.matchState = .noMatch
                }
            } catch is CancellationError {
                // Ignore
            } catch {
                self.matchState = .error(error.localizedDescription)
            }
        }
    }

    func resetMatchState() {
        searchTask?.cancel()
        matchState = .idle
        saveState = .idle
    }

    // MARK: - Playlists

    func fetchPlaylists() async {
        isLoadingPlaylists = true
        do {
            playlists = try await service.getPlaylists()
        } catch {
            playlists = []
        }
        isLoadingPlaylists = false
    }

    // MARK: - Saving

    func saveToLikedSongs() {
        guard let track = matchedTrack else { return }
        saveState = .saving

        Task { [weak self] in
            guard let self else { return }
            do {
                try await self.service.saveTrack(id: track.id)
                self.saveState = .saved
            } catch {
                self.saveState = .error(error.localizedDescription)
            }
        }
    }

    func saveToPlaylist(playlistId: String) {
        guard let track = matchedTrack else { return }
        saveState = .saving

        Task { [weak self] in
            guard let self else { return }
            do {
                try await self.service.addTrackToPlaylist(playlistId: playlistId, trackUri: track.uri)
                self.saveState = .saved
            } catch {
                self.saveState = .error(error.localizedDescription)
            }
        }
    }

    func resetSaveState() {
        saveState = .idle
    }
}
