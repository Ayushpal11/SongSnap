import XCTest
@testable import SongDrop

final class SpotifyTrackMatcherTests: XCTestCase {

    // MARK: - Helpers

    private func makeSong(
        title: String,
        artist: String,
        duration: TimeInterval? = nil
    ) -> Song {
        Song(
            title: title,
            artist: artist,
            recognitionID: "test-id",
            recognizedAt: Date()
        )
    }

    private func makeTrack(
        id: String = "track-1",
        name: String,
        artistName: String,
        durationMs: Int = 200000
    ) -> SpotifyTrack {
        SpotifyTrack(
            id: id,
            name: name,
            artistName: artistName,
            albumName: "Test Album",
            artworkURL: nil,
            durationMs: durationMs,
            uri: "spotify:track:\(id)"
        )
    }

    // MARK: - Exact Match

    func testExactTitleAndArtistMatch() {
        let song = makeSong(title: "Blinding Lights", artist: "The Weeknd")
        let tracks = [
            makeTrack(name: "Blinding Lights", artistName: "The Weeknd"),
            makeTrack(id: "track-2", name: "Save Your Tears", artistName: "The Weeknd")
        ]

        let result = SpotifyTrackMatcher.bestMatch(for: song, among: tracks)
        XCTAssertEqual(result?.id, "track-1")
    }

    func testExactMatchWithDifferentOrder() {
        let song = makeSong(title: "Shape of You", artist: "Ed Sheeran")
        let tracks = [
            makeTrack(id: "track-1", name: "Perfect", artistName: "Ed Sheeran"),
            makeTrack(id: "track-2", name: "Shape of You", artistName: "Ed Sheeran")
        ]

        let result = SpotifyTrackMatcher.bestMatch(for: song, among: tracks)
        XCTAssertEqual(result?.id, "track-2")
    }

    // MARK: - Partial Match

    func testPartialTitleMatch() {
        let song = makeSong(title: "Blinding Lights", artist: "The Weeknd")
        let tracks = [
            makeTrack(name: "Blinding Lights (Live)", artistName: "The Weeknd")
        ]

        let result = SpotifyTrackMatcher.bestMatch(for: song, among: tracks)
        XCTAssertNotNil(result)
    }

    func testPartialArtistMatch() {
        let song = makeSong(title: "Bohemian Rhapsody", artist: "Queen")
        let tracks = [
            makeTrack(name: "Bohemian Rhapsody", artistName: "Queen ft. David Bowie")
        ]

        let result = SpotifyTrackMatcher.bestMatch(for: song, among: tracks)
        XCTAssertNotNil(result)
    }

    // MARK: - No Match

    func testNoMatchReturnsNil() {
        let song = makeSong(title: "Nonexistent Song", artist: "Unknown Artist")
        let tracks = [
            makeTrack(name: "Completely Different", artistName: "Other Artist")
        ]

        let result = SpotifyTrackMatcher.bestMatch(for: song, among: tracks)
        XCTAssertNil(result)
    }

    func testEmptyTracksReturnsNil() {
        let song = makeSong(title: "Blinding Lights", artist: "The Weeknd")
        let result = SpotifyTrackMatcher.bestMatch(for: song, among: [])
        XCTAssertNil(result)
    }

    // MARK: - Duration Tolerance

    func testDurationMatchWithinTolerance() {
        let song = makeSong(title: "Blinding Lights", artist: "The Weeknd", duration: 200)
        let tracks = [
            makeTrack(name: "Blinding Lights", artistName: "The Weeknd", durationMs: 210000)
        ]

        let result = SpotifyTrackMatcher.bestMatch(for: song, among: tracks)
        XCTAssertNotNil(result)
    }

    func testDurationMismatchOutsideTolerance() {
        let song = makeSong(title: "Blinding Lights", artist: "The Weeknd", duration: 200)
        let tracks = [
            makeTrack(name: "Blinding Lights", artistName: "The Weeknd", durationMs: 300000)
        ]

        let result = SpotifyTrackMatcher.bestMatch(for: song, among: tracks)
        // Should still match on title+artist, just without duration bonus
        XCTAssertNotNil(result)
    }

    // MARK: - Case Insensitivity

    func testCaseInsensitiveMatch() {
        let song = makeSong(title: "blinding lights", artist: "the weeknd")
        let tracks = [
            makeTrack(name: "Blinding Lights", artistName: "The Weeknd")
        ]

        let result = SpotifyTrackMatcher.bestMatch(for: song, among: tracks)
        XCTAssertNotNil(result)
    }

    // MARK: - Best Match Selection

    func testPicksBestMatchAmongMultiple() {
        let song = makeSong(title: "Shape of You", artist: "Ed Sheeran")
        let tracks = [
            makeTrack(id: "track-1", name: "Shape of You", artistName: "Ed Sheeran"),
            makeTrack(id: "track-2", name: "Shape of You (Remix)", artistName: "Ed Sheeran ft. Various"),
            makeTrack(id: "track-3", name: "Perfect", artistName: "Ed Sheeran")
        ]

        let result = SpotifyTrackMatcher.bestMatch(for: song, among: tracks)
        XCTAssertEqual(result?.id, "track-1")
    }

    func testPrefersExactArtistMatchOverPartialTitleMatch() {
        let song = makeSong(title: "Hello", artist: "Adele")
        let tracks = [
            makeTrack(id: "track-1", name: "Hello (Cover)", artistName: "Some Cover Artist"),
            makeTrack(id: "track-2", name: "Hello", artistName: "Adele")
        ]

        let result = SpotifyTrackMatcher.bestMatch(for: song, among: tracks)
        XCTAssertEqual(result?.id, "track-2")
    }
}
