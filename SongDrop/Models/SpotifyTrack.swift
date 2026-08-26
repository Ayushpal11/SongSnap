import Foundation

struct SpotifyTrack: Identifiable, Equatable, Hashable {
    let id: String
    let name: String
    let artistName: String
    let albumName: String
    let artworkURL: URL?
    let durationMs: Int
    let uri: String

    var durationFormatted: String {
        let totalSeconds = durationMs / 1000
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}
