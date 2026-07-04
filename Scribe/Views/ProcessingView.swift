import SwiftUI

struct ProcessingView: View {
    @ObservedObject var viewModel: TranscriptionViewModel

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            ProgressView(value: progressValue)
                .progressViewStyle(.linear)
                .padding(.horizontal, 40)

            Text(statusText)
                .font(.headline)

            Text("Keep Scribe open for the fastest results.")
                .font(.footnote)
                .foregroundStyle(.secondary)

            Spacer()

            Button("Cancel", role: .destructive) {
                viewModel.cancel()
            }
            .padding(.bottom, 24)
        }
        .navigationTitle("Transcribing")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
    }

    private var progressValue: Double? {
        switch viewModel.stage {
        case .transcribing(let progress):
            return progress
        default:
            return nil
        }
    }

    private var statusText: String {
        switch viewModel.stage {
        case .extractingAudio:
            return "Extracting audio…"
        case .transcribing(let progress):
            return "Transcribing… \(Int(progress * 100))%"
        default:
            return ""
        }
    }
}

#Preview {
    NavigationStack {
        ProcessingView(viewModel: TranscriptionViewModel())
    }
}
