import SwiftUI

struct PlaylistSelectionView: View {
    let playlists: [SpotifyPlaylist]
    let isLoading: Bool
    let onSelect: (SpotifyPlaylist?) -> Void
    let onCancel: () -> Void

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView("Loading playlists...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        Section {
                            Button {
                                onSelect(nil)
                            } label: {
                                Label("Liked Songs", systemImage: "heart.fill")
                                    .foregroundStyle(.red)
                            }
                        }

                        if !playlists.isEmpty {
                            Section("Your Playlists") {
                                ForEach(playlists) { playlist in
                                    Button {
                                        onSelect(playlist)
                                    } label: {
                                        HStack(spacing: 12) {
                                            if let url = playlist.imageURL {
                                                AsyncImage(url: url) { image in
                                                    image.resizable()
                                                } placeholder: {
                                                    Rectangle()
                                                        .fill(Color.gray.opacity(0.3))
                                                        .overlay(Image(systemName: "music.note.list").font(.caption))
                                                }
                                                .frame(width: 44, height: 44)
                                                .cornerRadius(6)
                                            } else {
                                                RoundedRectangle(cornerRadius: 6)
                                                    .fill(Color.gray.opacity(0.3))
                                                    .frame(width: 44, height: 44)
                                                    .overlay(Image(systemName: "music.note.list").font(.caption))
                                            }

                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(playlist.name)
                                                    .font(.body)
                                                    .foregroundStyle(.primary)
                                                Text("\(playlist.trackCount) tracks")
                                                    .font(.caption)
                                                    .foregroundStyle(.secondary)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Save to Spotify")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onCancel)
                }
            }
        }
    }
}
