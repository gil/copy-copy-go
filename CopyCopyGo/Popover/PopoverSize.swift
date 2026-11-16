import CoreGraphics

enum PopoverSize: String, CaseIterable, Identifiable, Sendable {
    case comfortable
    case compact

    var id: Self { self }

    var title: String {
        switch self {
        case .comfortable: "Comfortable"
        case .compact: "Compact"
        }
    }

    var contentSize: CGSize {
        switch self {
        case .comfortable: CGSize(width: 890, height: 626)
        case .compact: CGSize(width: 375, height: 667)
        }
    }
}
