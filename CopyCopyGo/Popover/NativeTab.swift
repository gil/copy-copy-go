import SwiftUI
@preconcurrency import Translation

struct NativeTab: View {
    let text: String
    let target: Locale.Language

    @State private var state = NativeTranslationState.preparing
    @State private var configuration: TranslationSession.Configuration?

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .task { await prepare() }
            .translationTask(configuration) { session in
                await translate(using: session)
            }
    }

    @ViewBuilder
    private var content: some View {
        if case .translated(let translation) = state {
            ScrollView {
                Text(translation)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
            }
        } else if let message = state.statusMessage {
            Text(message)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding()
        } else {
            ProgressView()
        }
    }

    private func prepare() async {
        guard let source = SourceLanguageDetector.detect(text) else {
            state = .couldNotDetect
            return
        }
        let status = await LanguageAvailability().status(from: source, to: target)
        state = .afterAvailabilityCheck(status)
        if state == .translating {
            configuration = TranslationSession.Configuration(source: source, target: target)
        }
    }

    private func translate(using session: TranslationSession) async {
        do {
            state = .translated(try await session.translate(text).targetText)
        } catch {
            state = .failed(error.localizedDescription)
        }
    }
}

#Preview {
    NativeTab(text: "Good morning, how are you today?", target: Locale.Language(identifier: "de"))
        .frame(width: 375, height: 667)
}
