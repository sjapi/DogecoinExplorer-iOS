//
//  WidgetSnapshotUnitTests.swift
//  DogecoinExplorerUnitTests
//
//  The tracked addresses the app shares with its widgets.
//

import XCTest
@testable import DogecoinExplorer

@MainActor
final class WidgetSnapshotUnitTests: XCTestCase {
    private var directory: URL!

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try FileManager.default.removeItem(at: directory)
    }

    private let tracked = [
        TrackedAddress(address: TestData.address, name: "Savings"),
        TrackedAddress(address: TestData.other, name: "Mining"),
    ]

    // MARK: - Store
    func testStoreReadsBackWhatItSaved() throws {
        let store = WidgetSnapshotStore(directory: directory)
        let snapshot = WidgetSnapshot(addresses: [
            .init(address: TestData.address, name: "Savings", order: 0),
            .init(address: TestData.other, name: "", order: 1),
        ])

        try store.save(snapshot)

        XCTAssertEqual(WidgetSnapshotStore(directory: directory).load(), snapshot)
    }

    func testStoreHasNothingBeforeTheFirstSave() {
        XCTAssertNil(WidgetSnapshotStore(directory: directory).load())
    }

    func testStoreIgnoresAnUnreadableFile() throws {
        let store = WidgetSnapshotStore(directory: directory)
        try Data("not json".utf8).write(to: XCTUnwrap(store.fileURL))

        XCTAssertNil(store.load())
    }

    /// No App Group container (not provisioned): nothing is shared, nothing fails.
    func testStoreWithoutAContainerDoesNothing() throws {
        let store = WidgetSnapshotStore(directory: nil)

        XCTAssertNoThrow(try store.save(WidgetSnapshot(addresses: [])))
        XCTAssertNil(store.load())
    }

    // MARK: - Publisher
    func testPublisherSavesTheAddressesInTheAppOrderAndReloadsTheWidgets() {
        let store = WidgetSnapshotStore(directory: directory)
        var reloads = 0

        WidgetSnapshotPublisher.publish(tracked, store: store) { reloads += 1 }

        XCTAssertEqual(store.load(), WidgetSnapshot(addresses: [
            .init(address: TestData.address, name: "Savings", order: 0),
            .init(address: TestData.other, name: "Mining", order: 1),
        ]))
        XCTAssertEqual(reloads, 1)
    }

    func testPublisherDoesNotReloadTheWidgetsWhenNothingChanged() {
        let store = WidgetSnapshotStore(directory: directory)
        var reloads = 0

        WidgetSnapshotPublisher.publish(tracked, store: store) { reloads += 1 }
        WidgetSnapshotPublisher.publish(tracked, store: store) { reloads += 1 }
        WidgetSnapshotPublisher.publish([], store: store) { reloads += 1 }

        XCTAssertEqual(reloads, 2)
        XCTAssertEqual(store.load(), WidgetSnapshot(addresses: []))
    }

    // MARK: - Storage changes
    func testEverySavedChangeOfTheListIsReported() throws {
        var reported: [[TrackedAddress]] = []
        let sut = InMemoryStorageManager(storageManager: FakeStorageManager()) { reported.append($0) }

        try sut.addNewAddress(address: TestData.address, name: "Savings")
        try sut.renameAddress(TestData.address, newName: "Cold")
        try sut.deleteAddress(TestData.address)

        XCTAssertEqual(reported, [
            [TrackedAddress(address: TestData.address, name: "Savings")],
            [TrackedAddress(address: TestData.address, name: "Cold")],
            [],
        ])
    }

    func testAFailedChangeIsNotReported() {
        let storage = FakeStorageManager(tracked)
        var reported: [[TrackedAddress]] = []
        let sut = InMemoryStorageManager(storageManager: storage) { reported.append($0) }
        storage.failWrites = true

        XCTAssertThrowsError(try sut.deleteAddress(TestData.address))
        XCTAssertTrue(reported.isEmpty)
    }
}
