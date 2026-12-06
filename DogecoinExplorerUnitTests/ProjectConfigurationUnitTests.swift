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
    
    func testHasAPrivacyManifest() throws {
        let url = try XCTUnwrap(app.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"))
        let manifest = try XCTUnwrap(NSDictionary(contentsOf: url) as? [String: Any])
        XCTAssertEqual(manifest["NSPrivacyTracking"] as? Bool, false)
        XCTAssertNotNil(manifest["NSPrivacyAccessedAPITypes"])
    }
    
    /// iPhone only: no iPad orientations left over from the template.
    func testHasNoIPadOrientations() {
        XCTAssertNil(info["UISupportedInterfaceOrientations~ipad"])
    }
    
    /// The synchronized folders must still ship every resource, and never copy the source Info.plist.
    func testBundlesResourcesFromSynchronizedFolders() throws {
        XCTAssertNotNil(app.url(forResource: "DogeSansVF", withExtension: "ttf"))
        XCTAssertNotNil(app.url(forResource: "LaunchScreen", withExtension: "storyboardc"))
        XCTAssertNotNil(app.url(forResource: "Assets", withExtension: "car"))
        let model = try XCTUnwrap(app.url(forResource: "AddressesTrackingDataModel", withExtension: "momd"))
        let versions = try XCTUnwrap(NSDictionary(contentsOf: model.appendingPathComponent("VersionInfo.plist")))
        XCTAssertEqual(versions["NSManagedObjectModel_CurrentVersionName"] as? String, "AddressesTrackingDataModel 2")
        XCTAssertNil(app.url(forResource: "Info", withExtension: "plist", subdirectory: "SupportingFiles"))
    }
}
