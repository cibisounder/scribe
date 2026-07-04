import CoreTransferable
import Foundation
import UniformTypeIdentifiers

enum TemporaryFileManager {
    static func uniqueURL(pathExtension: String) -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension(pathExtension)
    }
}

/// Wraps a picked Photos video so `PhotosPicker` copies the underlying file
/// straight to disk instead of loading the whole video into memory, which
/// matters for long recordings.
struct VideoTransferable: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { video in
            SentTransferredFile(video.url)
        } importing: { received in
            let destination = TemporaryFileManager.uniqueURL(
                pathExtension: received.file.pathExtension.isEmpty ? "mov" : received.file.pathExtension
            )
            if FileManager.default.fileExists(atPath: destination.path) {
                try FileManager.default.removeItem(at: destination)
            }
            try FileManager.default.copyItem(at: received.file, to: destination)
            return Self(url: destination)
        }
    }
}

enum VideoImporter {
    /// Copies a security-scoped Files URL into the app's own sandbox so the
    /// rest of the pipeline can work with a plain local file.
    static func copySecurityScoped(_ url: URL) async throws -> URL {
        let didStartAccessing = url.startAccessingSecurityScopedResource()
        defer {
            if didStartAccessing {
                url.stopAccessingSecurityScopedResource()
            }
        }

        let destination = TemporaryFileManager.uniqueURL(
            pathExtension: url.pathExtension.isEmpty ? "mov" : url.pathExtension
        )

        try await Task.detached(priority: .utility) {
            try FileManager.default.copyItem(at: url, to: destination)
        }.value

        return destination
    }
}
