//
//  InMemoryStorageManagerUnitTests.swift
//  DogecoinExplorerUnitTests
//

import XCTest
@testable import DogecoinExplorer

/// A storage whose writes can be made to fail.
final class FakeStorageManager: StorageManager {
    struct SaveError: Error {}

    var stored: [TrackedAddress]
    var failWrites = false
    private(set) var reads = 0

    init(_ stored: [TrackedAddress] = []) {
        self.stored = stored
    }

    var trackedAddresses: [TrackedAddress] {
        reads += 1
        return stored
    }

    func addNewAddress(address: String, name: String) throws {
        if failWrites { throw SaveError() }
        stored.removeAll { $0.address == address }
        stored.insert(TrackedAddress(address: address, name: name), at: 0)
    }

    func deleteAddress(_ address: String) throws {
        if failWrites { throw SaveError() }
        stored.removeAll { $0.address == address }
    }

    func renameAddress(_ address: String, newName: String) throws {
        if failWrites { throw SaveError() }
        stored = stored.map { $0.address == address ? TrackedAddress(address: address, name: newName) : $0 }
    }

    func getName(for address: String) -> String? {
        stored.first { $0.address == address }?.name
    }
}

@MainActor
final class InMemoryStorageManagerUnitTests: XCTestCase {
    private let saved = TrackedAddress(address: "DQL55LjFkYagcCdx9HXztYAepcXY3jb6Wa", name: "Andrew")

    func testReadsTheStorageOnce() {
        let storage = FakeStorageManager([saved])
        let sut = InMemoryStorageManager(storageManager: storage)

        XCTAssertEqual(sut.trackedAddresses, [saved])
        XCTAssertEqual(sut.trackedAddresses, [saved])
        XCTAssertEqual(storage.reads, 1)
    }

    func testNameIsKnownBeforeTheListWasRead() {
        let sut = InMemoryStorageManager(storageManager: FakeStorageManager([saved]))

        XCTAssertEqual(sut.getName(for: saved.address), "Andrew")
    }

    func testAddingAnAddressTwiceKeepsOneEntry() throws {
        let sut = InMemoryStorageManager(storageManager: FakeStorageManager([saved]))

        try sut.addNewAddress(address: saved.address, name: "Andrej")

        XCTAssertEqual(sut.trackedAddresses, [TrackedAddress(address: saved.address, name: "Andrej")])
    }

    func testFailedAddLeavesTheCacheUnchanged() {
        let storage = FakeStorageManager([saved])
        let sut = InMemoryStorageManager(storageManager: storage)
        storage.failWrites = true

        XCTAssertThrowsError(try sut.addNewAddress(address: "9wYpKfWNaWFtZ3KCqgoZM5AyYCz7S7juLV", name: "Pablo"))
        XCTAssertEqual(sut.trackedAddresses, [saved])
    }

    func testFailedDeleteLeavesTheCacheUnchanged() {
        let storage = FakeStorageManager([saved])
        let sut = InMemoryStorageManager(storageManager: storage)
        storage.failWrites = true

        XCTAssertThrowsError(try sut.deleteAddress(saved.address))
        XCTAssertEqual(sut.trackedAddresses, [saved])
    }

    func testFailedRenameLeavesTheCacheUnchanged() {
        let storage = FakeStorageManager([saved])
        let sut = InMemoryStorageManager(storageManager: storage)
        storage.failWrites = true

        XCTAssertThrowsError(try sut.renameAddress(saved.address, newName: "Andrej"))
        XCTAssertEqual(sut.getName(for: saved.address), "Andrew")
    }
}
