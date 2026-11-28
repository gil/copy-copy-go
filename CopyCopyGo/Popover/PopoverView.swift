import AppKit
import SwiftUI

struct PopoverView: View {
    @Bindable var store: TranslationStore
    let settings: Settings
    let onCaptureScreen: () -> Void

    @State private var isShowingSettings = false

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            content
                .frame(width: settings.popoverSize.contentSize.width, height: settings.popoverSize.contentSize.height)
        }
        .sheet(isPresented: $isShowingSettings) {
            SettingsView(settings: settings)
        }
    }

    private var header: some View {
        HStack {
            Picker("Engine", selection: $store.activeEngine) {
                ForEach(store.availableEngines) { engine in
                    Text(engine.title).tag(engine)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            // The segmented control keeps stale segment widths when the segment count changes.
            .id(store.availableEngines)
            .background(engineShortcuts)

            Button(action: onCaptureScreen) {
                Image(systemName: "text.viewfinder")
            }
            .buttonStyle(.borderless)
            .help("Translate text on screen")

            Button {
                isShowingSettings = true
            } label: {
                Image(systemName: "gearshape")
            }
            .buttonStyle(.borderless)
            .help("Settings")

            Button {
                NSApp.terminate(nil)
            } label: {
                Image(systemName: "power")
            }
            .buttonStyle(.borderless)
            .help("Quit Copy Copy Go")
        }
        .padding(8)
    }

    private var engineShortcuts: some View {
        ForEach(Array(store.availableEngines.enumerated()), id: \.element) { index, engine in
            Button(engine.title) { store.activeEngine = engine }
                .keyboardShortcut(KeyEquivalent(Character(String(index + 1))), modifiers: .command)
                .hidden()
        }
    }

    @ViewBuilder
    private var content: some View {
        if let text = store.text {
            ZStack {
                ForEach(store.availableEngines) { engine in
                    if store.loadedEngines.contains(engine) {
                        let isActive = engine == store.activeEngine
                        tab(for: engine, text: text)
                            .opacity(isActive ? 1 : 0)
                            .allowsHitTesting(isActive)
                    }
                }
            }
            .id(store.generation)
        } else {
            Text("Copy text twice, or pick text on screen, to translate.")
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private func tab(for engine: Engine, text: String) -> some View {
        switch engine {
        case .google:
            if let url = EngineURL.google(text: text, target: store.target) {
                WebTab(url: url)
            }
        case .deepL:
            if let url = EngineURL.deepL(text: text, target: store.target) {
                WebTab(url: url)
            }
        case .macOS:
            if let language = store.target.appleLanguage {
                NativeTab(text: text, target: language)
            }
        }
    }
}
