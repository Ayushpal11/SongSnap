import Foundation
#if os(iOS)
import UIKit
#endif

enum IdentificationState: Equatable {
    case idle
    case listening
    case matched(Song)
    case noMatch
    case permissionDenied
    case failed(String)
}

@MainActor
final class IdentificationViewModel: ObservableObject {

    @Published private(set) var state: IdentificationState = .idle

    private let service: MusicRecognitionService
    private var recognitionTask: Task<Void, Never>?

    init(service: MusicRecognitionService = ShazamRecognitionService()) {
        self.service = service
    }

    func startRecognition() {
        guard state != .listening else { return }
        state = .listening
        recognitionTask?.cancel()
        recognitionTask = Task { [weak self] in
            guard let self else { return }
            do {
                for try await event in self.service.start() {
                    switch event {
                    case .started:
                        break
                    case .matched(let song):
                        self.state = .matched(song)
                    case .noMatch:
                        self.state = .noMatch
                    }
                }
            } catch is CancellationError {
                // Stopped intentionally by the user.
            } catch RecognitionError.permissionDenied {
                self.state = .permissionDenied
            } catch let error as RecognitionError {
                if case .interruption = error {
                    self.state = .idle
                } else {
                    self.state = .failed(error.localizedDescription)
                }
            } catch {
                self.state = .failed(error.localizedDescription)
            }
        }
    }

    func stopRecognition() {
        service.stop()
        recognitionTask?.cancel()
        recognitionTask = nil
        if state == .listening {
            state = .idle
        }
    }

    func resetToIdle() {
        stopRecognition()
        state = .idle
    }

    func openSettings() {
        #if os(iOS)
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
        #endif
    }
}
