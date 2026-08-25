Build Phase 1 of my project "SongDrop", an iOS music recognition app.

Goal:
Create a minimal SwiftUI iOS app that lets the user tap "Identify Song", captures audio from the device microphone, uses Apple's ShazamKit to identify the currently playing song, and displays the matched song information.

Tech stack:
- Swift
- SwiftUI
- ShazamKit
- AVFoundation

Phase 1 scope ONLY:
1. Create a clean SwiftUI project structure.
2. Request and handle microphone permission.
3. Configure AVAudioSession for recording.
4. Capture microphone audio using AVAudioEngine.
5. Integrate ShazamKit for music recognition.
6. Create a MusicRecognitionService abstraction so the UI is not coupled directly to ShazamKit.
7. Create a Song model containing:
   - title
   - artist
   - album
   - artworkURL
   - duration
   - recognitionID
   - recognizedAt
8. Create three screens/states:
   - Home: "Identify Song" button
   - Listening: show listening/recording state
   - Result: show song title, artist, album and artwork
9. Handle:
   - microphone permission denied
   - no match found
   - recognition failure
   - audio session interruption
   - stopping recognition
10. Do NOT implement Spotify, backend, database, authentication, AI agents, background listening, or playlist functionality yet.

Architecture requirements:
- Keep UI, models, audio capture and recognition logic separated.
- Use protocols/interfaces where appropriate so ShazamKit can later be replaced by another recognition provider.
- Keep the code production-quality and testable.
- Avoid unnecessary dependencies.
- Use Swift concurrency where appropriate.
- Add comments only where they clarify non-obvious logic.

Before coding:
1. Inspect the project structure.
2. Explain the proposed architecture briefly.
3. Identify required Info.plist permissions and ShazamKit configuration.
4. Then implement Phase 1 incrementally.
5. After implementation, run/build the project and fix compilation errors.

Acceptance criteria:
I should be able to run the app on a real iPhone, tap "Identify Song", play a song near the phone, and within several seconds see the recognized song's title, artist, album and artwork.

Do not move beyond Phase 1.