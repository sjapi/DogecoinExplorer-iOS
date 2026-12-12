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

    /// The widget extension ships inside the app, with its own copy of DogeSans.
    func testEmbedsTheWidgetExtension() throws {
        let url = try XCTUnwrap(app.builtInPlugInsURL?.appending(path: "DogecoinExplorerWidgets.appex"))
        let widgets = try XCTUnwrap(Bundle(url: url))
        XCTAssertEqual(widgets.bundleIdentifier, "sjapi.DogeExplorerApp-iOS.Widgets")
        let fileExtension = widgets.infoDictionary?["NSExtension"] as? [String: Any]
        XCTAssertEqual(fileExtension?["NSExtensionPointIdentifier"] as? String, "com.apple.widgetkit-extension")
        XCTAssertEqual(widgets.infoDictionary?["UIAppFonts"] as? [String], ["DogeSansVF.ttf"])
        XCTAssertNotNil(widgets.url(forResource: "DogeSansVF", withExtension: "ttf"))
    }

    /// The app and the widgets share the tracked addresses through the App Group.
    func testHasTheAppGroupContainer() {
        XCTAssertNotNil(FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: WidgetSnapshotStore.appGroup))
        XCTAssertNotNil(WidgetSnapshotStore.shared.fileURL)
    }
}
