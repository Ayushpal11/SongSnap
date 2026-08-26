import Foundation

struct SpotifyTrackMatcher {
    static func bestMatch(for song: Song, among tracks: [SpotifyTrack]) -> SpotifyTrack? {
        guard !tracks.isEmpty else { return nil }

        let scored = tracks.map { track in
            (track: track, score: Self.score(song: song, track: track))
        }

        return scored
            .filter { $0.score > 0 }
            .sorted { $0.score > $1.score }
            .first?.track
    }

    private static func score(song: Song, track: SpotifyTrack) -> Double {
        var result: Double = 0

        let songTitle = song.title.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        let trackName = track.name.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)

        if songTitle == trackName {
            result += 50
        } else if trackName.contains(songTitle) || songTitle.contains(trackName) {
            result += 30
        }

        let songArtist = song.artist.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        let trackArtist = track.artistName.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)

        if songArtist == trackArtist {
            result += 50
        } else if trackArtist.contains(songArtist) || songArtist.contains(trackArtist) {
            result += 30
        }

        if let songDuration = song.duration, songDuration > 0 {
            let tolerance = songDuration * 0.1
            let trackDuration = Double(track.durationMs) / 1000.0
            if abs(songDuration - trackDuration) <= tolerance {
                result += 20
            }
        }

        return result
    }
}
