import SwiftUI

struct SpotifyConnectView: View {
    let onConnect: () -> Void
    let isConnecting: Bool

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: "music.note.list")
                    .foregroundStyle(.green)
                Text("Spotify")
                    .font(.headline)
            }

            if isConnecting {
                ProgressView("Connecting...")
            } else {
                Button {
                    onConnect()
                } label: {
                    Label("Connect Spotify", systemImage: "link")
                        .font(.subheadline.weight(.medium))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.bordered)
                .tint(.green)
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
    }
}

struct SpotifyMatchView: View {
    let track: SpotifyTrack
    let onSave: () -> Void
    let isSaving: Bool

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                Text("Spotify Match")
                    .font(.headline)
            }

            HStack(spacing: 12) {
                if let url = track.artworkURL {
                    AsyncImage(url: url) { image in
                        image.resizable().aspectRatio(contentMode: .fill)
                    } placeholder: {
                        Rectangle().fill(Color.gray.opacity(0.2))
                            .overlay(Image(systemName: "music.note"))
                    }
                    .frame(width: 48, height: 48)
                    .cornerRadius(8)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(track.name)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                    Text(track.artistName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Text(track.albumName)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }

                Spacer()

                Text(track.durationFormatted)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if isSaving {
                ProgressView("Saving...")
            } else {
                Button {
                    onSave()
                } label: {
                    Label("Save to Spotify", systemImage: "plus.circle.fill")
                        .font(.subheadline.weight(.medium))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
    }
}

struct SpotifySavedView: View {
    let onDone: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 40))
                .foregroundStyle(.green)
            Text("Added to Spotify")
                .font(.headline)
            Button("Done", action: onDone)
                .buttonStyle(.borderedProminent)
                .tint(.green)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
    }
}
