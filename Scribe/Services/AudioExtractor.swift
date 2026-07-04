import AVFoundation
import Foundation

struct ExtractedAudio {
    let url: URL
    let duration: TimeInterval
}

/// Extracts the audio track from a video file and can carve bounded
/// time-range chunks out of it, both as local temporary files.
struct AudioExtractor {
    func extractFullAudio(from videoURL: URL) async throws -> ExtractedAudio {
        let asset = AVURLAsset(url: videoURL)

        let audioTracks = try await asset.loadTracks(withMediaType: .audio)
        guard !audioTracks.isEmpty else { throw TranscriptionError.noAudioTrack }

        let duration = try await asset.load(.duration).seconds
        guard duration.isFinite, duration > 0 else { throw TranscriptionError.emptyAudio }

        let outputURL = TemporaryFileManager.uniqueURL(pathExtension: "m4a")
        try await export(asset: asset, timeRange: nil, to: outputURL)

        return ExtractedAudio(url: outputURL, duration: duration)
    }

    func extractChunk(from audioURL: URL, range: ClosedRange<TimeInterval>) async throws -> URL {
        let asset = AVURLAsset(url: audioURL)
        let timeRange = CMTimeRange(
            start: CMTime(seconds: range.lowerBound, preferredTimescale: 600),
            end: CMTime(seconds: range.upperBound, preferredTimescale: 600)
        )
        let outputURL = TemporaryFileManager.uniqueURL(pathExtension: "m4a")
        try await export(asset: asset, timeRange: timeRange, to: outputURL)
        return outputURL
    }

    private func export(asset: AVAsset, timeRange: CMTimeRange?, to outputURL: URL) async throws {
        guard let session = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetAppleM4A) else {
            throw TranscriptionError.recognitionFailed("Couldn't prepare the audio for transcription.")
        }
        session.outputURL = outputURL
        session.outputFileType = .m4a
        if let timeRange {
            session.timeRange = timeRange
        }

        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            session.exportAsynchronously {
                switch session.status {
                case .completed:
                    continuation.resume()
                case .cancelled:
                    continuation.resume(throwing: CancellationError())
                default:
                    let message = session.error?.localizedDescription ?? "Audio export failed."
                    continuation.resume(throwing: TranscriptionError.recognitionFailed(message))
                }
            }
        }
    }
}
