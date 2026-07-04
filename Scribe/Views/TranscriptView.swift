import SwiftUI
import UIKit

struct TranscriptView: View {
    @ObservedObject var viewModel: TranscriptionViewModel
    @State private var exportURL: URL?
    @State private var didCopy = false

    var body: some View {
        TextEditor(text: $viewModel.transcriptText)
            .padding(.horizontal, 12)
            .padding(.top, 8)
            .navigationTitle(viewModel.suggestedFileName)
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("New Video") {
                        viewModel.reset()
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        UIPasteboard.general.string = viewModel.transcriptText
                        didCopy = true
                    } label: {
                        Label("Copy", systemImage: didCopy ? "checkmark" : "doc.on.doc")
                    }

                    if let exportURL {
                        ShareLink(item: exportURL) {
                            Label("Export", systemImage: "square.and.arrow.up")
                        }
                    }
                }
            }
            .task(id: viewModel.transcriptText) {
                exportURL = try? writeTranscriptToTemporaryFile()
            }
            .onChange(of: didCopy) { copied in
                guard copied else { return }
                Task {
                    try? await Task.sleep(nanoseconds: 1_500_000_000)
                    didCopy = false
                }
            }
    }

    private func writeTranscriptToTemporaryFile() throws -> URL {
        let fileName = viewModel.suggestedFileName.isEmpty ? "Transcript" : viewModel.suggestedFileName
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(fileName)
            .appendingPathExtension("txt")
        try viewModel.transcriptText.write(to: url, atomically: true, encoding: .utf8)
        return url
    }
}

#Preview {
    NavigationStack {
        TranscriptView(viewModel: TranscriptionViewModel())
    }
}
