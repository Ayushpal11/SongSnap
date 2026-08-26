Implement Phase 2 of SongDrop.

Current state:
Phase 1 is complete. The iOS app can:
- Capture microphone audio
- Use ShazamKit to identify a song
- Display title, artist, album and artwork
- Handle recognition errors

Goal:
Connect the identified song to Spotify and allow the user to save it to Spotify.

Tech stack:
- Swift
- SwiftUI
- Spotify Web API
- OAuth 2.0 Authorization Code with PKCE

Phase 2 scope:

1. Create a Spotify Developer application configuration.
2. Implement Spotify OAuth using PKCE.
3. Add a "Connect Spotify" flow.
4. Store the authenticated Spotify user's session securely using iOS Keychain.
5. After ShazamKit identifies a song:
   - Search Spotify using artist + song title.
   - Find the best matching Spotify track.
   - Display the Spotify match to the user.
6. Add a "Save to Spotify" button.
7. Allow the user to:
   - Save the track to Spotify Liked Songs.
   - Select one of their Spotify playlists.
   - Add the track to the selected playlist.
8. Fetch the user's playlists from Spotify.
9. Allow the user to select a default playlist.
10. Prevent duplicate additions where practical.
11. Handle:
   - Spotify not connected
   - OAuth cancellation
   - expired access token
   - refresh token flow
   - song not found on Spotify
   - playlist unavailable
   - API errors
   - network errors

Architecture:

Keep the existing Phase 1 recognition architecture intact.

Add:

MusicRecognitionService
        ↓
Song
        ↓
SpotifyService
        ├── authenticate()
        ├── searchTrack()
        ├── getCurrentUser()
        ├── getPlaylists()
        ├── saveTrack()
        └── addTrackToPlaylist()

Create a SpotifyTrack model separate from the existing Song model.

Do NOT put Spotify API calls directly inside SwiftUI Views.

Create a protocol such as:

SpotifyProvider

so the implementation can later be mocked for unit tests.

Security:
- Never hardcode a Spotify client secret in the iOS application.
- Use PKCE because this is a public/mobile client.
- Store sensitive OAuth tokens in Keychain.
- Request only the Spotify scopes actually required.
- Do not log access tokens or refresh tokens.

UX:

After recognition:

🎵 Blinding Lights
The Weeknd

Spotify match:
✓ Blinding Lights — The Weeknd

[ Save to Spotify ]

If Spotify is not connected:

[ Connect Spotify ]

After tapping Save:

Choose destination:

♡ Liked Songs
📁 My Discoveries
📁 Late Night
📁 Other playlists...

Then:

✓ Added to Spotify

Important:
Use Spotify's current Web API documentation and current playlist endpoints. Do not rely on deprecated Spotify tutorials or endpoints.

Before modifying code:
1. Inspect the existing Phase 1 implementation.
2. Reuse existing models/services where appropriate.
3. Explain the Phase 2 architecture briefly.
4. Implement incrementally.
5. Build and test after each major component.
6. Fix all compilation errors.
7. Add unit tests for Spotify track matching and playlist-selection logic.

Do NOT implement:
- Background listening
- AI agents
- Web app
- Backend
- Other music providers
- AI playlist generation

Those belong to later phases.

Acceptance criteria:

I can:

1. Open SongDrop.
2. Tap Identify Song.
3. Identify a song.
4. Connect my Spotify account.
5. See the matching Spotify track.
6. Tap Save to Spotify.
7. Choose a playlist.
8. See the song successfully added to that Spotify playlist.

Stop when Phase 2 is complete.