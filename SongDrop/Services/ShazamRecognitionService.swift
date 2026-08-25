import AVFoundation
import ShazamKit

final class ShazamRecognitionService: NSObject, MusicRecognitionService {

    private let audioEngine = AVAudioEngine()
    private var session: SHSession?
    private var continuation: AsyncThrowingStream<RecognitionEvent, Error>.Continuation?
    private var interruptionObserver: (any NSObjectProtocol)?

    func start() -> AsyncThrowingStream<RecognitionEvent, Error> {
        stop()

        return AsyncThrowingStream { [weak self] continuation in
            guard let self else {
                continuation.finish()
                return
            }
            self.continuation = continuation

            Task { [weak self] in
                guard let self else { return }
                do {
                    try await self.beginCapture()
                    continuation.yield(.started)
                } catch {
                    continuation.finish(throwing: error)
                    return
                }

                let session = SHSession()
                session.delegate = self
                self.session = session

                let input = self.audioEngine.inputNode
                let format = input.outputFormat(forBus: 0)
                input.installTap(onBus: 0, bufferSize: 4096, format: format) { buffer, _ in
                    session.matchStreamingBuffer(buffer, at: nil)
                }
                do {
                    try self.audioEngine.start()
                } catch {
                    continuation.finish(throwing: RecognitionError.audioSessionFailed(underlying: error))
                    return
                }

                self.observeAudioInterruptions()
            }
        }
    }

    func stop() {
        audioEngine.inputNode.removeTap(onBus: 0)
        if audioEngine.isRunning {
            audioEngine.stop()
        }
        session = nil
        if let observer = interruptionObserver {
            NotificationCenter.default.removeObserver(observer)
            interruptionObserver = nil
        }
        finishContinuation(nil)
    }

    /// Requests mic permission and activates the recording session before capture starts.
    private func beginCapture() async throws {
        guard await requestPermission() else {
            throw RecognitionError.permissionDenied
        }
        do {
            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(.record, mode: .measurement)
            try audioSession.setActive(true)
        } catch {
            throw RecognitionError.audioSessionFailed(underlying: error)
        }
    }

    private func requestPermission() async -> Bool {
        await withCheckedContinuation { continuation in
            AVAudioSession.sharedInstance().requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
    }

    private func observeAudioInterruptions() {
        interruptionObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let info = notification.userInfo,
                  let typeRaw = info[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: typeRaw)
            else { return }
            if type == .began {
                self?.stop()
                self?.finishContinuation(RecognitionError.interruption)
            }
        }
    }

    private func finishContinuation(_ error: Error?) {
        continuation?.finish(throwing: error)
        continuation = nil
    }
}

extension ShazamRecognitionService: SHSessionDelegate {

    func session(_ session: SHSession, didFind match: SHMatch) {
        guard let mediaItem = match.mediaItems.first else {
            finishContinuation(RecognitionError.providerFailed(underlying: NSError(domain: "ShazamKit", code: -1)))
            return
        }
        let song = Song(
            title: mediaItem.title ?? "Unknown Title",
            artist: mediaItem.artist ?? "Unknown Artist",
            album: mediaItem.album,
            artworkURL: mediaItem.artworkURL,
            duration: mediaItem.duration.map(TimeInterval.init),
            recognitionID: mediaItem.identifier.uuidString,
            recognizedAt: Date()
        )
        stop()
        continuation?.yield(.matched(song))
    }

    func session(_ session: SHSession, didNotFindMatchFor signature: SHSignature, error: Error?) {
        if let error {
            finishContinuation(RecognitionError.providerFailed(underlying: error))
        } else {
            stop()
            continuation?.yield(.noMatch)
        }
    }
}
