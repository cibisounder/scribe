import Foundation

enum TranscriptionError: LocalizedError {
    case noAudioTrack
    case notAuthorized
    case recognizerUnavailable
    case onDeviceUnsupported
    case emptyAudio
    case recognitionFailed(String)

    var errorDescription: String? {
        switch self {
        case .noAudioTrack:
            return "This video doesn't contain an audio track."
        case .notAuthorized:
            return "Speech recognition permission was denied. Enable it in Settings > Privacy & Security > Speech Recognition."
        case .recognizerUnavailable:
            return "Speech recognition isn't available right now. Please try again."
        case .onDeviceUnsupported:
            return "On-device transcription isn't available for this language on this iPhone. Download dictation support in Settings > General > Keyboard > Dictation Languages."
        case .emptyAudio:
            return "This video doesn't contain any audio to transcribe."
        case .recognitionFailed(let message):
            return message
        }
    }
}
