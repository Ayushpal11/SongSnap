import Foundation

enum RecognitionEvent {
    case started
    case matched(Song)
    case noMatch
}

enum RecognitionError: Error, LocalizedError {
    case permissionDenied
    case audioSessionFailed(underlying: Error)
    case interruption
    case providerFailed(underlying: Error)

    var errorDescription: String? {
        switch self {
        case .permissionDenied:
            return "Microphone access was denied. Enable it in Settings to identify songs."
        case .audioSessionFailed(let underlying):
            return "Could not start audio capture: \(underlying.localizedDescription)"
        case .interruption:
            return "Recognition was interrupted."
        case .providerFailed(let underlying):
            return "Recognition failed: \(underlying.localizedDescription)"
        }
    }
}

protocol MusicRecognitionService: AnyObject {
    /// Streams recognition lifecycle events until stopped or failed.
    func start() -> AsyncThrowingStream<RecognitionEvent, Error>
    func stop()
}
