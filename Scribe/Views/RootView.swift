import SwiftUI

struct RootView: View {
    @StateObject private var viewModel = TranscriptionViewModel()

    var body: some View {
        NavigationStack {
            content
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.stage {
        case .idle:
            HomeView(viewModel: viewModel)
        case .extractingAudio, .transcribing:
            ProcessingView(viewModel: viewModel)
        case .completed:
            TranscriptView(viewModel: viewModel)
        }
    }
}

#Preview {
    RootView()
}
