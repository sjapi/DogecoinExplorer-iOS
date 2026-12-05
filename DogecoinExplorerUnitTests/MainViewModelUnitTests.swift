//
//  MainViewModelUnitTests.swift
//  DogecoinExplorerUnitTests
//

import XCTest
@testable import DogecoinExplorer

@MainActor
final class MainViewModelUnitTests: XCTestCase {
    private var network: FakeNetworkManager!
    private var storage: FakeStorageManager!
    private var sut: MainViewModelImpl!
    private var recorder: StateRecorder<MainViewState>!

    override func setUp() async throws {
        try await super.setUp()
        network = FakeNetworkManager()
        storage = FakeStorageManager([
            TrackedAddress(address: TestData.address, name: "Mine"),
            TrackedAddress(address: TestData.other, name: "Other"),
        ])
        sut = MainViewModelImpl(networkManager: network, storageManager: storage)
        recorder = StateRecorder(sut.observableViewState)
    }

    private var messages: [String] {
        recorder.states.compactMap { if case .message(let text) = $0 { return text } else { return nil } }
    }

    private var pushed: Bool {
        recorder.states.contains { if case .push = $0 { return true } else { return false } }
    }

    private var loaderFinished: Bool {
        recorder.states.contains { if case .finishLoader = $0 { return true } else { return false } }
    }

    // MARK: - List
    func testFailedDeleteKeepsTheRow() {
        storage.failWrites = true

        XCTAssertFalse(sut.deleteAddress(at: IndexPath(row: 0, section: 0)))
        XCTAssertEqual(sut.trackedAddresses.count, 2)
        XCTAssertEqual(messages, ["Could not save the change"])
    }
}
