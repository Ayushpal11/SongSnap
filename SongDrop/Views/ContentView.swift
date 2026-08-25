import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = IdentificationViewModel()

    var body: some View {
        NavigationStack {
            switch viewModel.state {
            case .idle, .failed:
                HomeView(
                    onIdentify: viewModel.startRecognition,
                    errorMessage: errorMessage
                )
            case .listening:
                ListeningView(onCancel: viewModel.stopRecognition)
            case .matched(let song):
                ResultView(song: song) {
                    viewModel.resetToIdle()
                }
            case .noMatch:
                NoMatchView {
                    viewModel.startRecognition()
                } dismiss: {
                    viewModel.resetToIdle()
                }
            case .permissionDenied:
                PermissionDeniedView(openSettings: viewModel.openSettings)
            }
        }
    }

    private var errorMessage: String? {
        if case .failed(let message) = viewModel.state { return message }
        return nil
    }
}

struct HomeView: View {
    let onIdentify: () -> Void
    let errorMessage: String?

    var body: some View {
        VStack(spacing: 32) {
            Spacer()
            Image(systemName: "music.note")
                .font(.system(size: 72))
                .foregroundStyle(.tint)
            Text("SongDrop")
                .font(.largeTitle.bold())
            if let errorMessage {
                Text(errorMessage)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            Spacer()
            Button {
                onIdentify()
            } label: {
                Label("Identify Song", systemImage: "waveform")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
            }
            .buttonStyle(.borderedProminent)
            .padding(.horizontal, 32)
        }
    }
}

struct ListeningView: View {
    let onCancel: () -> Void

    @State private var scale: CGFloat = 1

    var body: some View {
        VStack(spacing: 40) {
            Spacer()
            ZStack {
                Circle()
                    .fill(Color.accentColor.opacity(0.15))
                    .frame(width: 160, height: 160)
                    .scaleEffect(scale)
                    .opacity(2 - Double(scale))
                Image(systemName: "waveform")
                    .font(.system(size: 64))
                    .foregroundStyle(.tint)
            }
            .onAppear {
                withAnimation(.easeOut(duration: 1).repeatForever(autoreverses: false)) {
                    scale = 1.6
                }
            }
            Text("Listening...")
                .font(.title2.weight(.medium))
            Spacer()
            Button("Stop", action: onCancel)
                .buttonStyle(.bordered)
                .padding(.bottom, 40)
        }
    }
}

struct ResultView: View {
    let song: Song
    let done: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                AsyncImage(url: song.artworkURL) { image in
                    image.resizable().aspectRatio(contentMode: .fit)
                } placeholder: {
                    Rectangle().fill(Color.gray.opacity(0.2))
                        .overlay(Image(systemName: "music.note").font(.largeTitle))
                }
                .frame(maxWidth: 300)
                .cornerRadius(12)
                .shadow(radius: 8)

                VStack(spacing: 8) {
                    Text(song.title).font(.title2.bold())
                    Text(song.artist).font(.title3)
                    if let album = song.album {
                        Text(album).font(.subheadline).foregroundStyle(.secondary)
                    }
                    if let duration = song.duration {
                        Text(String(format: "%.0f sec", duration))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Button("Done", action: done)
                    .buttonStyle(.borderedProminent)
            }
            .padding()
        }
        .navigationTitle("Match Found")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct NoMatchView: View {
    let retry: () -> Void
    let dismiss: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "questionmark.circle")
                .font(.system(size: 56))
                .foregroundStyle(.secondary)
            Text("No Match Found")
                .font(.title2.bold())
            Text("We couldn't identify that song. Try again with the music playing clearly.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal)
            HStack(spacing: 16) {
                Button("Try Again", action: retry)
                    .buttonStyle(.borderedProminent)
                Button("Back", action: dismiss)
                    .buttonStyle(.bordered)
            }
            Spacer()
        }
    }
}

struct PermissionDeniedView: View {
    let openSettings: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "mic.slash")
                .font(.system(size: 56))
                .foregroundStyle(.secondary)
            Text("Microphone Access Required")
                .font(.title3.bold())
            Text("SongDrop needs microphone access to identify songs. Enable it in Settings.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal)
            Button("Open Settings", action: openSettings)
                .buttonStyle(.borderedProminent)
            Spacer()
        }
    }
}
