enum Engine: String, CaseIterable, Identifiable, Sendable {
    case google
    case deepL
    case macOS

    var id: Self { self }

    var title: String {
        switch self {
        case .google: "Google"
        case .deepL: "DeepL"
        case .macOS: "macOS"
        }
    }
}
