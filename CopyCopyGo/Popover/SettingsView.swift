import ServiceManagement
import SwiftUI

struct SettingsView: View {
    @Bindable var settings: Settings
    @Environment(\.dismiss) private var dismiss
    @State private var opensAtLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        Form {
            Picker("Preferred engine", selection: $settings.preferredEngine) {
                ForEach(Engine.allCases) { engine in
                    Text(engine.title).tag(engine)
                }
            }
            Picker("Target language", selection: $settings.targetLanguage) {
                ForEach(TargetLanguage.all) { language in
                    Text(language.name).tag(language)
                }
            }
            Picker("Popup size", selection: $settings.popoverSize) {
                ForEach(PopoverSize.allCases) { size in
                    Text(size.title).tag(size)
                }
            }
            Toggle("Open at login", isOn: Binding(get: { opensAtLogin }, set: { setOpensAtLogin($0) }))
            LabeledContent("Version", value: appVersion)
        }
        .formStyle(.grouped)
        .frame(width: 320)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }
            }
        }
    }

    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
    }

    private func setOpensAtLogin(_ enabled: Bool) {
        if enabled {
            try? SMAppService.mainApp.register()
        } else {
            try? SMAppService.mainApp.unregister()
        }
        opensAtLogin = SMAppService.mainApp.status == .enabled
    }
}
