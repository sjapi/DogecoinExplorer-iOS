//
//  ProjectConfigurationUnitTests.swift
//  DogecoinExplorerUnitTests
//
//  What the built app declares to iOS and the App Store.
//

import XCTest
@testable import DogecoinExplorer

final class ProjectConfigurationUnitTests: XCTestCase {
    private var app: Bundle { Bundle(for: CoreDataStorageManager.self) }
    private var info: [String: Any] { app.infoDictionary ?? [:] }
    
    /// The app bundles OpenSSL, used only for TLS: exempt, so no export compliance question on every upload.
    func testDeclaresExemptEncryption() {
        XCTAssertEqual(info["ITSAppUsesNonExemptEncryption"] as? Bool, false)
    }

}
