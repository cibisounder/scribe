import Foundation

@MainActor
final class TranscriptionViewModel: ObservableObject {
    enum Stage: Equatable {
        case idle
        case extractingAudio
        case transcribing(progress: Double)
        case completed
    }

    @Published private(set) var stage: Stage = .idle
    @Published var transcriptText: String = ""
    @Published private(set) var suggestedFileName: String = "Transcript"
    @Published var errorMessage: String?

    private var activeTask: Task<Void, Never>?
    private let audioExtractor = AudioExtractor()
    private let transcriptionEngine: TranscriptionEngine = OnDeviceSpeechTranscriptionEngine()

    func process(videoURL: URL) {
        activeTask?.cancel()
        errorMessage = nil
        transcriptText = ""
        suggestedFileName = videoURL.deletingPathExtension().lastPathComponent
        stage = .extractingAudio

        activeTask = Task { [weak self] in
            await self?.runPipeline(videoURL: videoURL)
        }
    }

    func cancel() {
        activeTask?.cancel()
    }

    func reset() {
        activeTask?.cancel()
        stage = .idle
        transcriptText = ""
        errorMessage = nil
    }

    private func runPipeline(videoURL: URL) async {
        let backgroundTask = BackgroundTask.begin(name: "com.scribe.transcription")
        defer { BackgroundTask.end(backgroundTask) }
        defer { try? FileManager.default.removeItem(at: videoURL) }

        do {
            let authorized = await OnDeviceSpeechTranscriptionEngine.requestAuthorization()
            guard authorized else { throw TranscriptionError.notAuthorized }
            try Task.checkCancellation()

            let audio = try await audioExtractor.extractFullAudio(from: videoURL)
            defer { try? FileManager.default.removeItem(at: audio.url) }

            let ranges = ChunkPlanner.chunks(totalDuration: audio.duration)
            guard !ranges.isEmpty else { throw TranscriptionError.emptyAudio }

            var combinedText = ""
            for (index, range) in ranges.enumerated() {
                try Task.checkCancellation()
                stage = .transcribing(progress: Double(index) / Double(ranges.count))

                let chunkURL = try await audioExtractor.extractChunk(from: audio.url, range: range)
                defer { try? FileManager.default.removeItem(at: chunkURL) }

                let chunkText = try await transcriptionEngine.transcribe(fileURL: chunkURL)
                if !combinedText.isEmpty, !chunkText.isEmpty {
                    combinedText += " "
                }
                combinedText += chunkText
                transcriptText = combinedText
            }

            stage = .completed
        } catch {
            if Task.isCancelled {
                stage = .idle
            } else {
                errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
                stage = .idle
            }
        }
    }
}
