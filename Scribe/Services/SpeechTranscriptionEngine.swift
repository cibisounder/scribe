import Foundation
import Speech

protocol TranscriptionEngine {
    func transcribe(fileURL: URL) async throws -> String
}

/// Transcribes short audio files using Apple's on-device speech recognizer.
/// `requiresOnDeviceRecognition` is always `true` so recognition never
/// silently falls back to a server-based request — if on-device support
/// isn't available, we surface a clear error instead.
struct OnDeviceSpeechTranscriptionEngine: TranscriptionEngine {
    private let recognizer: SFSpeechRecognizer

    init(locale: Locale = .current) {
        if let recognizer = SFSpeechRecognizer(locale: locale) {
            self.recognizer = recognizer
        } else if let fallback = SFSpeechRecognizer(locale: Locale(identifier: "en-US")) {
            self.recognizer = fallback
        } else {
            preconditionFailure("Speech recognition is not supported on this device.")
        }
    }

    static func requestAuthorization() async -> Bool {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status == .authorized)
            }
        }
    }

    func transcribe(fileURL: URL) async throws -> String {
        guard recognizer.isAvailable else { throw TranscriptionError.recognizerUnavailable }
        guard recognizer.supportsOnDeviceRecognition else { throw TranscriptionError.onDeviceUnsupported }

        let request = SFSpeechURLRecognitionRequest(url: fileURL)
        request.requiresOnDeviceRecognition = true
        request.shouldReportPartialResults = false
        request.addsPunctuation = true

        final class TaskBox: @unchecked Sendable {
            var task: SFSpeechRecognitionTask?
        }
        let box = TaskBox()

        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<String, Error>) in
                var didResume = false
                box.task = recognizer.recognitionTask(with: request) { result, error in
                    if didResume { return }
                    if let error {
                        didResume = true
                        continuation.resume(throwing: TranscriptionError.recognitionFailed(error.localizedDescription))
                        return
                    }
                    guard let result, result.isFinal else { return }
                    didResume = true
                    continuation.resume(returning: result.bestTranscription.formattedString)
                }
            }
        } onCancel: {
            box.task?.cancel()
        }
    }
}
