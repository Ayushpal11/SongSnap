import Foundation

struct Song: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let artist: String
    let album: String?
    let artworkURL: URL?
    let duration: TimeInterval?
    let recognitionID: String
    let recognizedAt: Date

    init(
        title: String,
        artist: String,
        album: String? = nil,
        artworkURL: URL? = nil,
        duration: TimeInterval? = nil,
        recognitionID: String,
        recognizedAt: Date = .init()
    ) {
        self.title = title
        self.artist = artist
        self.album = album
        self.artworkURL = artworkURL
        self.duration = duration
        self.recognitionID = recognitionID
        self.recognizedAt = recognizedAt
    }
}
