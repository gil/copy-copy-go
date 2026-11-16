import SwiftUI

struct SettingsView: View {
    @Bindable var settings: Settings
    @Environment(\.dismiss) private var dismiss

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
        }
        .formStyle(.grouped)
        .frame(width: 320)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }
            }
        }
    }
}
