import PhotosUI
import SwiftUI

struct HomeView: View {
    @ObservedObject var viewModel: TranscriptionViewModel

    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var isPreparingVideo = false
    @State private var isFileImporterPresented = false

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            VStack(spacing: 12) {
                Image(systemName: "waveform")
                    .font(.system(size: 56))
                    .foregroundStyle(.tint)
                Text("Scribe")
                    .font(.largeTitle.bold())
                Text("Turn any video into a transcript, entirely on your iPhone.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }

            Spacer()

            VStack(spacing: 12) {
                PhotosPicker(selection: $selectedPhotoItem, matching: .videos) {
                    Label("Choose from Photos", systemImage: "photo.on.rectangle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

                Button {
                    isFileImporterPresented = true
                } label: {
                    Label("Choose from Files", systemImage: "folder")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
            }
            .padding(.horizontal, 24)
            .disabled(isPreparingVideo)

            if isPreparingVideo {
                ProgressView("Preparing video…")
            }

            Spacer()
        }
        .padding(.bottom, 24)
        .alert(
            "Couldn't transcribe that video",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { isPresented in
                    if !isPresented { viewModel.errorMessage = nil }
                }
            )
        ) {
            Button("OK", role: .cancel) { viewModel.errorMessage = nil }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .fileImporter(
            isPresented: $isFileImporterPresented,
            allowedContentTypes: [.movie],
            allowsMultipleSelection: false
        ) { result in
            handleFileImporterResult(result)
        }
        .onChange(of: selectedPhotoItem) { newValue in
            guard let newValue else { return }
            handlePickedPhotoItem(newValue)
        }
    }

    private func handlePickedPhotoItem(_ item: PhotosPickerItem) {
        isPreparingVideo = true
        Task {
            defer {
                isPreparingVideo = false
                selectedPhotoItem = nil
            }
            do {
                guard let video = try await item.loadTransferable(type: VideoTransferable.self) else {
                    viewModel.errorMessage = "Couldn't load that video."
                    return
                }
                viewModel.process(videoURL: video.url)
            } catch {
                viewModel.errorMessage = error.localizedDescription
            }
        }
    }

    private func handleFileImporterResult(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let source = urls.first else { return }
            isPreparingVideo = true
            Task {
                defer { isPreparingVideo = false }
                do {
                    let localURL = try await VideoImporter.copySecurityScoped(source)
                    viewModel.process(videoURL: localURL)
                } catch {
                    viewModel.errorMessage = error.localizedDescription
                }
            }
        case .failure(let error):
            viewModel.errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    NavigationStack {
        HomeView(viewModel: TranscriptionViewModel())
    }
}
