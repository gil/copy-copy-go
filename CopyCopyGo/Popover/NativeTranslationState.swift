import Translation

enum NativeTranslationState: Equatable {
    case preparing
    case translating
    case translated(String)
    case couldNotDetect
    case notSupported
    case failed(String)

    static func afterAvailabilityCheck(_ status: LanguageAvailability.Status) -> NativeTranslationState {
        status == .unsupported ? .notSupported : .translating
    }

    var statusMessage: String? {
        switch self {
        case .couldNotDetect: "Couldn't detect language"
        case .notSupported: "Not supported"
        case .failed(let message): message
        case .preparing, .translating, .translated: nil
        }
    }
}
