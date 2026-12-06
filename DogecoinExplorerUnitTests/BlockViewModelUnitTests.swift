//
//  BlockViewModelUnitTests.swift
//  DogecoinExplorerUnitTests
//

import XCTest
@testable import DogecoinExplorer

@MainActor
final class BlockViewModelUnitTests: XCTestCase {
    private var network: FakeNetworkManager!
    private var requestedBlocks: [BlockID] = []

    override func setUp() async throws {
        try await super.setUp()
        network = FakeNetworkManager()
        requestedBlocks = []
        network.block = { id in
            await MainActor.run { self.requestedBlocks.append(id) }
            return TestData.block(height: 6_000_000)
        }
    }

    private func makeSUT(id: String = "6000000") -> (BlockViewModelImpl, StateRecorder<BlockViewState>) {
        let sut = BlockViewModelImpl(blockID: id, networkManager: network)
        return (sut, StateRecorder(sut.observableViewState))
    }

    private func count(_ recorder: StateRecorder<BlockViewState>, _ match: (BlockViewState) -> Bool) -> Int {
        recorder.states.filter(match).count
    }

    private func loaded(_ recorder: StateRecorder<BlockViewState>) -> Int {
        count(recorder) { if case .loaded = $0 { return true } else { return false } }
    }

    private func value(_ title: String, in sut: BlockViewModelImpl) -> String? {
        sut.cards.flatMap(\.rows).first { $0.title == title }?.value
    }

    // MARK: - Loading
    func testLoadsTheBlockItWasOpenedWith() async {
        let (sut, recorder) = makeSUT()

        sut.viewDidLoad()
        await waitUntil { self.loaded(recorder) >= 1 }

        guard case .loading = recorder.states.first else { return XCTFail("\(recorder.states)") }
        XCTAssertEqual(requestedBlocks.first, .height(6_000_000))
        XCTAssertEqual(sut.title, "Block 6 000 000")
        XCTAssertEqual(value("Height", in: sut), "6 000 000")
        XCTAssertEqual(value("Confirmations", in: sut), "10")
        XCTAssertEqual(value("Transactions", in: sut), "1")
        XCTAssertEqual(value("Reward", in: sut), "10 000,00 DOGE")
        XCTAssertEqual(value("Fees", in: sut), "0,50 DOGE")
        XCTAssertEqual(value("Size", in: sut), "1,2 kB")
        XCTAssertEqual(value("Difficulty", in: sut), "12 345 679")
        XCTAssertEqual(value("Hash", in: sut), "blockhash")
        XCTAssertEqual(sut.cards.first?.style, .highlighted)
    }

    func testUnknownBlockFailsWithARetry() async {
        network.block = { _ in throw NetworkError.api(message: "height outside indexed chain") }
        let (sut, recorder) = makeSUT(id: "99999999")

        sut.viewDidLoad()
        await waitUntil { self.count(recorder) { if case .failed = $0 { return true } else { return false } } == 1 }

        guard case .failed(let message) = recorder.states.last else { return XCTFail("\(recorder.states)") }
        XCTAssertEqual(message, "Block not found")

        network.block = { _ in TestData.block(height: 5) }
        sut.retry()
        await waitUntil { self.loaded(recorder) >= 1 }
        XCTAssertEqual(value("Height", in: sut), "5")
    }

    func testOfflineSaysSo() async {
        network.block = { _ in throw NetworkError.noConnection }
        let (sut, recorder) = makeSUT()

        sut.viewDidLoad()
        await waitUntil { self.count(recorder) { if case .failed = $0 { return true } else { return false } } == 1 }

        guard case .failed(let message) = recorder.states.last else { return XCTFail("\(recorder.states)") }
        XCTAssertEqual(message, "No internet connection")
    }

    func testBlockFoundBySearchIsShownWithoutLoadingItAgain() async {
        let sut = BlockViewModelImpl(block: TestData.block(height: 42), networkManager: network)
        let recorder = StateRecorder(sut.observableViewState)

        sut.viewDidLoad()

        guard case .loaded = recorder.states.first else { return XCTFail("\(recorder.states)") }
        XCTAssertEqual(value("Height", in: sut), "42")
        XCTAssertTrue(requestedBlocks.isEmpty)
    }

    // MARK: - Miner
    func testMinerIsThePoolPaidByTheCoinbase() async {
        network.block = { _ in TestData.block(height: 1, txs: ["cb", "t1"]) }
        network.transaction = { TestData.transaction($0, outputs: [(TestData.other, "10000")]) }
        network.labels = { addresses in
            [addresses[0]: AddressLabelModel(address: addresses[0], label: "ViaBTC", kind: "mining_pool", source: nil, conflict: false)]
        }
        let (sut, recorder) = makeSUT()

        sut.viewDidLoad()
        await waitUntil { self.loaded(recorder) >= 2 }

        XCTAssertEqual(value("Miner", in: sut), "ViaBTC")
    }

    func testMinerWithoutAPoolNameIsItsAddress() async {
        network.transaction = { TestData.transaction($0, outputs: [(TestData.other, "10000")]) }
        let (sut, recorder) = makeSUT()

        sut.viewDidLoad()
        await waitUntil { self.loaded(recorder) >= 2 }

        XCTAssertEqual(value("Miner", in: sut), TestData.other.shortAddress)
    }

    // MARK: - Transactions
    func testTransactionIdsAreCutLikeEveryOtherHash() async {
        network.block = { _ in TestData.block(height: 1, txs: [DogeChainFixtures.hash]) }
        let (sut, recorder) = makeSUT()

        sut.viewDidLoad()
        await waitUntil { self.loaded(recorder) >= 1 }

        XCTAssertEqual(sut.transactions.first?.title, "ca469638…9c2a2bbd")
    }

    func testTransactionsAreShownAPageAtATime() async {
        network.block = { _ in TestData.block(height: 1, txs: (0..<120).map { "tx\($0)" }) }
        let (sut, recorder) = makeSUT()

        sut.viewDidLoad()
        await waitUntil { self.loaded(recorder) >= 1 }

        XCTAssertEqual(sut.transactions.count, 50)
        XCTAssertEqual(sut.transactions.first?.subtitle, "Coinbase")
        XCTAssertNil(sut.transactions[1].subtitle)
        XCTAssertEqual(sut.transactions[1].title, "tx1")
        XCTAssertEqual(sut.transactionsTitle, "Transactions (120)")
        XCTAssertTrue(sut.hasMoreTransactions)

        sut.loadMoreTransactions()
        sut.loadMoreTransactions()

        XCTAssertEqual(sut.transactions.count, 120)
        XCTAssertFalse(sut.hasMoreTransactions)
        XCTAssertEqual(count(recorder) { if case .transactionsAppended = $0 { return true } else { return false } }, 2)
    }

    func testTappingATransactionOpensIt() async {
        network.block = { _ in TestData.block(height: 1, txs: ["cb", "t1"]) }
        network.transaction = { TestData.transaction($0) }
        let (sut, recorder) = makeSUT()
        sut.viewDidLoad()
        await waitUntil { self.loaded(recorder) >= 1 }

        sut.didSelectTransaction(at: 1)
        await waitUntil { self.count(recorder) { if case .openTransaction = $0 { return true } else { return false } } == 1 }

        let opened = recorder.states.compactMap { if case .openTransaction(let tx) = $0 { return tx.transaction.hash } else { return nil } }
        XCTAssertEqual(opened, ["t1"])
    }

    func testTransactionThatCannotBeLoadedSaysSo() async {
        network.block = { _ in TestData.block(height: 1, txs: ["cb", "t1"]) }
        let (sut, recorder) = makeSUT()
        sut.viewDidLoad()
        await waitUntil { self.loaded(recorder) >= 1 }
        network.transaction = { _ in throw NetworkError.noConnection }

        sut.didSelectTransaction(at: 1)
        await waitUntil { self.count(recorder) { if case .message = $0 { return true } else { return false } } == 1 }

        guard case .message(let text) = recorder.states.last(where: { if case .message = $0 { true } else { false } })
        else { return XCTFail() }
        XCTAssertEqual(text, "No internet connection")
    }

    // MARK: - Neighbours
    func testPreviousAndNextOpenTheNeighbouringBlocks() async {
        let (sut, recorder) = makeSUT()
        sut.viewDidLoad()
        await waitUntil { self.loaded(recorder) >= 1 }
        XCTAssertTrue(sut.hasPreviousBlock)
        XCTAssertTrue(sut.hasNextBlock)

        sut.didTapPreviousBlock()
        sut.didTapNextBlock()

        let opened = recorder.states.compactMap { if case .openBlock(let id) = $0 { return id } else { return nil } }
        XCTAssertEqual(opened, ["previoushash", "nexthash"])
    }

    func testGenesisAndNewestBlockHaveNoNeighbourOnOneSide() async {
        network.block = { _ in TestData.block(height: 0, previous: nil, next: nil) }
        let (sut, recorder) = makeSUT(id: "0")
        sut.viewDidLoad()
        await waitUntil { self.loaded(recorder) >= 1 }

        XCTAssertFalse(sut.hasPreviousBlock)
        XCTAssertFalse(sut.hasNextBlock)
        sut.didTapPreviousBlock()
        XCTAssertFalse(recorder.states.contains { if case .openBlock = $0 { true } else { false } })
    }
}
