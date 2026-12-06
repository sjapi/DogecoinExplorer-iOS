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
    func testReadingTheListChangesNothing() {
        for _ in 0..<5 {
            _ = sut.trackedAddresses
        }

        XCTAssertTrue(recorder.states.isEmpty)
    }

    func testAppearingTellsWhetherTheListIsEmpty() {
        sut.viewWillAppear()
        storage.stored = []
        sut = MainViewModelImpl(networkManager: network, storageManager: storage)
        recorder = StateRecorder(sut.observableViewState)
        sut.viewWillAppear()

        guard case .emptyList = recorder.states.last else { return XCTFail("\(recorder.states)") }
    }

    func testDeletingTheLastAddressShowsTheEmptyList() {
        XCTAssertTrue(sut.deleteAddress(at: IndexPath(row: 0, section: 0)))
        XCTAssertTrue(sut.deleteAddress(at: IndexPath(row: 0, section: 0)))

        XCTAssertTrue(recorder.states.contains { if case .emptyList = $0 { return true } else { return false } })
    }

    func testFailedDeleteKeepsTheRow() {
        storage.failWrites = true

        XCTAssertFalse(sut.deleteAddress(at: IndexPath(row: 0, section: 0)))
        XCTAssertEqual(sut.trackedAddresses.count, 2)
        XCTAssertEqual(messages, ["Could not save the change"])
    }

    // MARK: - Search
    func testPastedAddressWithNewlineIsAccepted() async {
        sut.didTapSearchButton(text: " \(TestData.address)\n")

        await waitUntil { self.loaderFinished }
        XCTAssertTrue(pushed, "\(messages)")
    }

    func testAddressWithCharactersOutsideBase58IsRejected() {
        // 34 characters, but 0, O, I and l are not Base58, and / would change the API path
        for text in ["D" + String(repeating: "0", count: 33),
                     "DH5yaieqoZN36fDVciNyRueRGvGLR3m/7L",
                     "XH5yaieqoZN36fDVciNyRueRGvGLR3mr7L",
                     // one mistyped character: the Base58Check checksum does not match
                     "DH5yaieqoZN36fDVciNyRueRGvGLR3mr7M"] {
            XCTAssertEqual(text.count, 34)
            sut.didTapSearchButton(text: text)
        }

        XCTAssertEqual(messages, Array(repeating: "Invalid address format", count: 4))
        XCTAssertTrue(network.requestedPages.isEmpty)
    }

    func testSearchLoadsTheFirstPage() async {
        sut.didTapSearchButton(text: TestData.address)
        await waitUntil { self.loaderFinished }

        XCTAssertEqual(network.requestedPages, [1])
    }

    func testOfflineSearchSaysSo() async {
        network.summary = { _ in throw NetworkError.noConnection }

        sut.didTapSearchButton(text: TestData.address)
        await waitUntil { self.loaderFinished }

        XCTAssertEqual(messages, ["No internet connection"])
    }

    func testHeightOpensTheBlock() async {
        network.block = { _ in TestData.block(height: 6_000_000) }

        sut.didTapSearchButton(text: "6000000")
        await waitUntil { self.loaderFinished }

        let heights = recorder.states.compactMap { if case .pushBlock(let block) = $0 { return block.height } else { return nil } }
        XCTAssertEqual(heights, [6_000_000], "\(messages)")
    }

    func testTransactionHashOpensTheTransaction() async {
        let txid = String(repeating: "ab", count: 32)
        network.search = { _ in .transaction(txid) }
        network.transaction = { TestData.transaction($0) }

        sut.didTapSearchButton(text: txid)
        await waitUntil { self.loaderFinished }

        let hashes = recorder.states.compactMap { if case .pushTransaction(let tx) = $0 { return tx.transaction.hash } else { return nil } }
        XCTAssertEqual(hashes, [txid], "\(messages)")
    }

    func testUnknownHashSaysNothingFound() async {
        sut.didTapSearchButton(text: String(repeating: "0", count: 64))
        await waitUntil { self.loaderFinished }

        XCTAssertEqual(messages, ["Nothing found"])
    }

    // MARK: - Paste
    func testPastedAddressIsSearched() async {
        sut.didTapPaste(text: " \(TestData.address)\n")
        await waitUntil { self.loaderFinished }

        XCTAssertTrue(pushed)
        XCTAssertEqual(network.requestedPages, [1])
    }

    func testEmptyPasteboardSaysSo() {
        sut.didTapPaste(text: nil)
        sut.didTapPaste(text: " \n")

        XCTAssertEqual(messages, ["Nothing to paste: copy an address first", "Nothing to paste: copy an address first"])
        XCTAssertTrue(network.requestedPages.isEmpty)
    }

    func testPastedTextThatIsNothingSaysWhatTheFieldTakes() {
        sut.didTapPaste(text: "hello")

        XCTAssertEqual(messages, ["Enter an address, a transaction hash or a block height"])
    }

    func testTextThatIsNothingSaysWhatTheFieldTakes() {
        sut.didTapSearchButton(text: "hello")

        XCTAssertEqual(messages, ["Enter an address, a transaction hash or a block height"])
        XCTAssertTrue(network.requestedPages.isEmpty)
    }
}
