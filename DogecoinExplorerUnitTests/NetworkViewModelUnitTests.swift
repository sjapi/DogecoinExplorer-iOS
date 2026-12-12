//
//  NetworkViewModelUnitTests.swift
//  DogecoinExplorerUnitTests
//

import XCTest
@testable import DogecoinExplorer

/// The `data` of a saved v3 answer in Fixtures.
func v3Fixture<T: Decodable & Sendable>(_ name: String, as type: T.Type = T.self) -> T {
    try! JSONDecoder().decode(V3Response<T>.self, from: Data(DogeChainFixtures.file(name).utf8)).data
}

/// Counts calls from any thread.
final class CallCounter: @unchecked Sendable {
    private let lock = NSLock()
    private var _count = 0
    var count: Int { lock.withLock { _count } }
    func increment() { lock.withLock { _count += 1 } }
}

@MainActor
final class NetworkViewModelUnitTests: XCTestCase {
    private var network: FakeNetworkManager!
    private var sut: NetworkViewModelImpl!
    private var recorder: StateRecorder<NetworkViewState>!
    /// 1 796 570 500: 82 s after the newest block of the fixture.
    private let now = Date(timeIntervalSince1970: 1_796_570_500)

    override func setUp() async throws {
        try await super.setUp()
        network = FakeNetworkManager()
        network.networkStatus = { v3Fixture("v3-network") }
        network.fees = { v3Fixture("v3-fees") }
        network.supply = { v3Fixture("v3-supply") }
        network.latestBlocks = { v3Fixture("v3-blocks-latest", as: LatestBlocksModel.self).blocks }
        network.labels = { _ in v3Fixture("v3-labels", as: AddressLabelsModel.self).labels }
        makeSUT()
    }

    private func makeSUT(refreshInterval: Duration = .seconds(30)) {
        let now = self.now
        sut = NetworkViewModelImpl(networkManager: network, refreshInterval: refreshInterval, now: { now })
        recorder = StateRecorder(sut.observableViewState)
    }

    private func count(_ match: (NetworkViewState) -> Bool) -> Int {
        recorder.states.filter(match).count
    }

    private var loadedCount: Int { count { if case .loaded = $0 { true } else { false } } }
    private var endRefreshingCount: Int { count { if case .endRefreshing = $0 { true } else { false } } }
    private var messages: [String] {
        recorder.states.compactMap { if case .message(let text) = $0 { text } else { nil } }
    }
    private var failures: [String] {
        recorder.states.compactMap { if case .failed(let text) = $0 { text } else { nil } }
    }

    private func card(_ title: String) -> NetworkCard? {
        sut.cards.first { $0.title == title }
    }

    private func value(_ row: String, in card: String) -> String? {
        self.card(card)?.rows.first { $0.title == row }?.value
    }

    // MARK: - Load
    func testFirstLoadShowsTheLoaderThenEveryCard() async {
        sut.viewDidLoad()
        guard case .loading = recorder.states.first else { return XCTFail("\(recorder.states)") }

        await waitUntil { self.loadedCount == 1 }
        XCTAssertEqual(sut.cards.map(\.title), ["Network", "Mempool", "Fees", "Supply"])
        XCTAssertEqual(sut.cards.first?.style, .highlighted)
        XCTAssertEqual(sut.cards.dropFirst().map(\.style), [.plain, .plain, .plain])
    }

    func testSummaryCard() async {
        sut.viewDidLoad()
        await waitUntil { self.loadedCount == 1 }

        XCTAssertEqual(card("Network")?.rows, [
            NetworkCard.Row(title: "Block height", value: "6 487 390"),
            NetworkCard.Row(title: "Hashrate", value: "2,19 PH/s"),
            NetworkCard.Row(title: "Difficulty", value: "57 785 784"),
            // the price opens its chart
            NetworkCard.Row(title: "DOGE price", value: "0,049 USD", link: .charts),
        ])
    }

    func testMempoolFeesAndSupplyCards() async {
        sut.viewDidLoad()
        await waitUntil { self.loadedCount == 1 }

        XCTAssertEqual(value("Pending transactions", in: "Mempool"), "46")
        XCTAssertEqual(value("Size", in: "Mempool"), "44,2 kB")
        XCTAssertEqual(value("In the next block", in: "Mempool"), "46 transactions")

        XCTAssertEqual(value("Lowest rate", in: "Fees"), "0,01 DOGE/kB")
        XCTAssertEqual(value("Median rate", in: "Fees"), "0,3134 DOGE/kB")
        XCTAssertEqual(value("Highest rate", in: "Fees"), "4,0533 DOGE/kB")
        XCTAssertEqual(value("Simple payment (226 B)", in: "Fees"), "0,12 DOGE")

        XCTAssertEqual(value("Total supply", in: "Supply"), "157 046 402 859,07 DOGE")
        XCTAssertEqual(value("Per block", in: "Supply"), "10 000,00 DOGE")
        XCTAssertEqual(value("Per year", in: "Supply"), "5 259 600 000 DOGE")
        XCTAssertEqual(value("Inflation, next 12 months", in: "Supply"), "3,35 %")
    }

    func testLatestBlocksWithPoolNames() async {
        var askedLabels: [String] = []
        network.labels = { addresses in
            askedLabels = addresses
            return v3Fixture("v3-labels", as: AddressLabelsModel.self).labels
        }
        sut.viewDidLoad()
        await waitUntil { self.loadedCount == 1 }

        XCTAssertEqual(Set(askedLabels), ["DBfThwN6PMLrwcEfWBNqeqM1wbhdshbr5P", "DTZSTXecLmSXpRGSfht4tAMyqra1wsL7xb",
                                         "D8AXXiGEZeZnMKTKnC9AWB3YUU4jfMAmYU"])
        XCTAssertEqual(sut.blocks.count, 3)
        let newest = sut.blocks[0]
        XCTAssertEqual(newest.height, "6 487 390")
        XCTAssertEqual(newest.age, "1 min ago")
        XCTAssertEqual(newest.details, "6 txs · 2,6 kB")
        XCTAssertEqual(newest.miner, "Mining-Dutch")
        XCTAssertEqual(newest.accessibilityLabel, "Block 6 487 390, 1 min ago, 6 transactions, 2,6 kB, mined by Mining-Dutch")
        XCTAssertEqual(sut.blocks[1].miner, "AntPool")
        // no pool name: the payout address, shortened
        XCTAssertEqual(sut.blocks[2].miner, "D8AXXi…fMAmYU")
    }

    func testMissingPriceAndFailedLabelsLeaveTheRestAlone() async {
        let status: NetworkStatusModel = v3Fixture("v3-network")
        network.networkStatus = {
            NetworkStatusModel(network: status.network, blockCount: status.blockCount, bestBlockHash: status.bestBlockHash,
                               hashrate: status.hashrate, mempool: status.mempool, priceUSD: nil)
        }
        network.fees = { throw NetworkError.timeout }
        network.labels = { _ in throw NetworkError.timeout }
        sut.viewDidLoad()
        await waitUntil { self.loadedCount == 1 }

        XCTAssertEqual(card("Network")?.rows.map(\.title), ["Block height", "Hashrate", "Difficulty"])
        XCTAssertEqual(sut.cards.map(\.title), ["Network", "Mempool", "Supply"])
        XCTAssertEqual(sut.blocks[0].miner, "DBfThw…shbr5P")
        XCTAssertTrue(messages.isEmpty)
    }

    func testEverythingFailingShowsTheError() async {
        network.networkStatus = { throw NetworkError.noConnection }
        network.fees = { throw NetworkError.noConnection }
        network.supply = { throw NetworkError.noConnection }
        network.latestBlocks = { throw NetworkError.noConnection }
        sut.viewDidLoad()

        await waitUntil { !self.failures.isEmpty }
        XCTAssertEqual(failures, ["No internet connection"])
        XCTAssertTrue(sut.cards.isEmpty)
        XCTAssertTrue(sut.blocks.isEmpty)
    }

    // MARK: - Refresh
    func testPullToRefreshReloadsAndEnds() async {
        sut.viewDidLoad()
        await waitUntil { self.loadedCount == 1 }
        let status: NetworkStatusModel = v3Fixture("v3-network")
        network.networkStatus = {
            NetworkStatusModel(network: status.network, blockCount: 6_487_391, bestBlockHash: status.bestBlockHash,
                               hashrate: status.hashrate, mempool: status.mempool, priceUSD: status.priceUSD)
        }

        sut.refresh()

        await waitUntil { self.endRefreshingCount == 1 }
        XCTAssertEqual(loadedCount, 2)
        XCTAssertEqual(value("Block height", in: "Network"), "6 487 391")
    }

    func testFailedRefreshKeepsTheNumbersAndSaysWhy() async {
        sut.viewDidLoad()
        await waitUntil { self.loadedCount == 1 }
        network.networkStatus = { throw NetworkError.timeout }
        network.fees = { throw NetworkError.timeout }
        network.supply = { throw NetworkError.timeout }
        network.latestBlocks = { throw NetworkError.timeout }

        sut.refresh()

        await waitUntil { self.endRefreshingCount == 1 }
        XCTAssertEqual(messages, ["The server takes too long to answer"])
        XCTAssertEqual(sut.cards.map(\.title), ["Network", "Mempool", "Fees", "Supply"])
        XCTAssertTrue(failures.isEmpty)
    }

    func testRefreshAfterAFailedFirstLoadShowsTheCards() async {
        network.networkStatus = { throw NetworkError.noConnection }
        network.fees = { throw NetworkError.noConnection }
        network.supply = { throw NetworkError.noConnection }
        network.latestBlocks = { throw NetworkError.noConnection }
        sut.viewDidLoad()
        await waitUntil { !self.failures.isEmpty }
        network.networkStatus = { v3Fixture("v3-network") }

        sut.refresh()

        await waitUntil { self.endRefreshingCount == 1 }
        XCTAssertEqual(sut.cards.map(\.title), ["Network", "Mempool"])
    }

    func testRefreshWhileLoadingDoesNotStartAnotherLoad() async {
        let calls = CallCounter()
        network.networkStatus = {
            calls.increment()
            try await Task.sleep(for: .milliseconds(100))
            return v3Fixture("v3-network")
        }
        sut.viewDidLoad()
        sut.refresh()
        sut.refresh()

        await waitUntil { self.endRefreshingCount == 1 }
        XCTAssertEqual(calls.count, 1)
        XCTAssertEqual(loadedCount, 1)
    }

    // MARK: - Auto refresh
    func testAutoRefreshRunsOnlyWhileVisible() async {
        let calls = CallCounter()
        network.networkStatus = {
            calls.increment()
            return v3Fixture("v3-network")
        }
        makeSUT(refreshInterval: .milliseconds(50))
        sut.viewDidLoad()
        await waitUntil { self.loadedCount == 1 }
        XCTAssertEqual(calls.count, 1)

        sut.viewWillAppear()
        await waitUntil { calls.count >= 3 }

        sut.viewDidDisappear()
        try? await Task.sleep(for: .milliseconds(30))
        let callsWhenHidden = calls.count
        try? await Task.sleep(for: .milliseconds(200))
        XCTAssertEqual(calls.count, callsWhenHidden)
        XCTAssertTrue(messages.isEmpty)
        XCTAssertEqual(endRefreshingCount, 0, "an automatic refresh does not touch the refresh control")
    }

    func testFailedAutoRefreshIsSilent() async {
        makeSUT(refreshInterval: .milliseconds(30))
        sut.viewDidLoad()
        await waitUntil { self.loadedCount == 1 }
        let calls = CallCounter()
        network.networkStatus = {
            calls.increment()
            throw NetworkError.timeout
        }
        network.fees = { throw NetworkError.timeout }
        network.supply = { throw NetworkError.timeout }
        network.latestBlocks = { throw NetworkError.timeout }

        sut.viewWillAppear()
        await waitUntil { calls.count >= 2 }
        sut.viewDidDisappear()

        XCTAssertTrue(messages.isEmpty)
        XCTAssertTrue(failures.isEmpty)
    }

    func testAppearingTwiceRunsOneTimer() async {
        let calls = CallCounter()
        network.networkStatus = {
            calls.increment()
            return v3Fixture("v3-network")
        }
        makeSUT(refreshInterval: .milliseconds(100))
        sut.viewDidLoad()
        await waitUntil { self.loadedCount == 1 }

        sut.viewWillAppear()
        sut.viewWillAppear()
        try? await Task.sleep(for: .milliseconds(150))
        sut.viewDidDisappear()

        XCTAssertEqual(calls.count, 2)
    }

    // MARK: - Routing
    func testTappingABlockOpensItByHeight() async {
        sut.viewDidLoad()
        await waitUntil { self.loadedCount == 1 }

        sut.didSelectBlock(at: 1)

        guard case .openBlock(let id) = recorder.states.last else { return XCTFail("\(recorder.states)") }
        XCTAssertEqual(id, "6487389")
    }

    func testRichListAndChartsRows() {
        sut.didTapRichList()
        guard case .openRichList = recorder.states.last else { return XCTFail("\(recorder.states)") }

        sut.didTapCharts()
        guard case .openCharts = recorder.states.last else { return XCTFail("\(recorder.states)") }
    }

    func testTitle() {
        XCTAssertEqual(sut.title, "Network")
    }
}
