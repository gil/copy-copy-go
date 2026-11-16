import XCTest

extension XCTestCase {
    func makeTemporaryDefaults() -> UserDefaults {
        let suiteName = "CopyCopyGoTests.\(UUID().uuidString)"
        addTeardownBlock {
            UserDefaults.standard.removePersistentDomain(forName: suiteName)
        }
        return UserDefaults(suiteName: suiteName)!
    }
}
