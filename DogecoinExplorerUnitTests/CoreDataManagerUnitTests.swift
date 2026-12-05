//
//  CoreDataManagerUnitTests.swift
//  DogecoinExplorerUnitTests
//

import XCTest
import CoreData
@testable import DogecoinExplorer

@MainActor
final class CoreDataManagerUnitTests: XCTestCase {
    private let address1 = "DQL55LjFkYagcCdx9HXztYAepcXY3jb6Wa"
    private let address2 = "9wYpKfWNaWFtZ3KCqgoZM5AyYCz7S7juLV"

    private var sut: CoreDataStorageManager!
    private var tempDirectory: URL!

    override func setUp() async throws {
        try await super.setUp()
        // an in-memory store: the tests never touch the addresses saved by the app
        sut = CoreDataStorageManager(container: CoreDataStorageManager.makeContainer(inMemory: true))
        tempDirectory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tempDirectory, withIntermediateDirectories: true)
    }

    override func tearDown() async throws {
        sut = nil
        try? FileManager.default.removeItem(at: tempDirectory)
        try await super.tearDown()
    }

    // MARK: - Basics
    func testAddNewTrackedAddress() throws {
        try sut.addNewAddress(address: address1, name: "Andrew")

        XCTAssertEqual(sut.trackedAddresses, [TrackedAddress(address: address1, name: "Andrew")])
    }

    func testNewestAddressComesFirst() throws {
        try sut.addNewAddress(address: address1, name: "Andrew")
        try sut.addNewAddress(address: address2, name: "Pablo")

        XCTAssertEqual(sut.trackedAddresses.map(\.address), [address2, address1])
    }

    func testDeleteTracking() throws {
        try sut.addNewAddress(address: address1, name: "Andrew")
        try sut.addNewAddress(address: address2, name: "Pablo")

        try sut.deleteAddress(address1)

        XCTAssertEqual(sut.trackedAddresses, [TrackedAddress(address: address2, name: "Pablo")])
    }

    func testRenameAddress() throws {
        try sut.addNewAddress(address: address1, name: "Andrew")

        try sut.renameAddress(address1, newName: "Andrej")

        XCTAssertEqual(sut.trackedAddresses, [TrackedAddress(address: address1, name: "Andrej")])
    }

    func testGetTrackingName() throws {
        try sut.addNewAddress(address: address1, name: "Andrew")

        XCTAssertEqual(sut.getName(for: address1), "Andrew")
        XCTAssertNil(sut.getName(for: address2))
    }

    // MARK: - Duplicates
    func testAddingTheSameAddressTwiceKeepsOneEntry() throws {
        try sut.addNewAddress(address: address1, name: "Andrew")
        try sut.addNewAddress(address: address1, name: "Andrej")

        XCTAssertEqual(sut.trackedAddresses, [TrackedAddress(address: address1, name: "Andrej")])
    }

    // MARK: - Store loading
    func testStoreFromTheFirstModelVersionIsMigrated() throws {
        let storeURL = tempDirectory.appendingPathComponent("v1.sqlite")

        // a store written by the 2023 version of the app, without createdAt
        let momd = try XCTUnwrap(Bundle(for: CoreDataStorageManager.self)
            .url(forResource: "AddressesTrackingDataModel", withExtension: "momd"))
        let v1Model = try XCTUnwrap(NSManagedObjectModel(contentsOf: momd.appendingPathComponent("AddressesTrackingDataModel.mom")))
        XCTAssertNil(v1Model.entitiesByName["TrackedAddressEntity"]?.attributesByName["createdAt"])
        let v1 = NSPersistentContainer(name: "AddressesTrackingDataModel", managedObjectModel: v1Model)
        v1.persistentStoreDescriptions = [NSPersistentStoreDescription(url: storeURL)]
        v1.loadPersistentStores { _, error in XCTAssertNil(error) }
        let old = NSEntityDescription.insertNewObject(forEntityName: "TrackedAddressEntity", into: v1.viewContext)
        old.setValue(address1, forKey: "address")
        old.setValue("Old", forKey: "name")
        try v1.viewContext.save()
        try v1.persistentStoreCoordinator.persistentStores.forEach { try v1.persistentStoreCoordinator.remove($0) }

        let migrated = CoreDataStorageManager(container: CoreDataStorageManager.makeContainer(storeURL: storeURL))
        XCTAssertEqual(migrated.trackedAddresses, [TrackedAddress(address: address1, name: "Old")])

        try migrated.addNewAddress(address: address2, name: "New")
        XCTAssertEqual(migrated.trackedAddresses.map(\.address), [address2, address1])
    }

    func testUnreadableStoreDoesNotCrashTheApp() throws {
        let storeURL = tempDirectory.appendingPathComponent("broken.sqlite")
        try Data("not a database".utf8).write(to: storeURL)

        let manager = CoreDataStorageManager(container: CoreDataStorageManager.makeContainer(storeURL: storeURL))

        XCTAssertEqual(manager.trackedAddresses, [])
        try manager.addNewAddress(address: address1, name: "Andrew")
        XCTAssertEqual(manager.trackedAddresses.count, 1)
    }
}
