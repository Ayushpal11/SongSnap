import Foundation

struct SpotifyPlaylist: Identifiable, Equatable {
    let id: String
    let name: String
    let imageURL: URL?
    let trackCount: Int
    let ownerName: String
    let isPublic: Bool
    let isCollaborative: Bool
}
