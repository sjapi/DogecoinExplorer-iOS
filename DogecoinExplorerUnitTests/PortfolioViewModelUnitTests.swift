//
//  PortfolioViewModelUnitTests.swift
//  DogecoinExplorerUnitTests
//

import XCTest
@testable import DogecoinExplorer

/// A price each test chooses.
final class FakePriceService: PriceService, @unchecked Sendable {
    var price: () async throws -> Decimal? = { Decimal(string: "0.1") }

    func priceUSD() async throws -> Decimal? { try await price() }
}

/// The most requests running at once.
final class ConcurrencyMeter: @unchecked Sendable {
    private let lock = NSLock()
    private var running = 0
    private var _peak = 0
    private var _total = 0

    var peak: Int { lock.withLock { _peak } }
    var total: Int { lock.withLock { _total } }

    func enter() {
        lock.withLock {
            running += 1
            _total += 1
            _peak = max(_peak, running)
        }
    }

    func leave() {
        lock.withLock { running -= 1 }
    }
}

@MainActor
final class PortfolioViewModelUnitTests: XCTestCase {
    private var network: FakeNetworkManager!
    private var storage: FakeStorageManager!
    private var price: FakePriceService!
    private var clock: TestClock!
    private var meter: ConcurrencyMeter!
    private var balances: [String: String]!
    private var sut: PortfolioViewModelImpl!
    private var recorder: StateRecorder<PortfolioViewState>!

    override func setUp() async throws {
        try await super.setUp()
        network = FakeNetworkManager()
        storage = FakeStorageManager([
            TrackedAddress(address: TestData.address, name: "Mine"),
            TrackedAddress(address: TestData.other, name: "Other"),
        ])
        price = FakePriceService()
        clock = TestClock()
        meter = ConcurrencyMeter()
        balances = [TestData.address: "100.5", TestData.other: "20"]
        network.address = { [unowned self] address, _ in
            meter.enter()
            defer { meter.leave() }
            try await Task.sleep(nanoseconds: 20_000_000)
            guard let balance = await MainActor.run(body: { self.balances[address] }) else {
                throw NetworkError.badServerResponse
            }
            return PortfolioTestData.address(address, balance: balance)
        }
        makeSUT()
    }

    private func makeSUT() {
        sut = PortfolioViewModelImpl(networkManager: network, storageManager: storage, priceService: price,
                                     maxAge: 60, now: { [clock] in clock!.now })
        recorder = StateRecorder(sut.observableViewState)
    }

    private var loaded: Portfolio? {
        if case .loaded(let portfolio) = recorder.states.last { return portfolio }
        return nil
    }

    private func refreshAndWait() async {
        let count = recorder.states.count
        sut.refresh()
        await waitUntil {
            self.recorder.states.count > count && {
                if case .loading = self.recorder.states.last { return false } else { return true }
            }()
        }
    }

    func testTotalAddsUpEveryTrackedAddress() async {
        await refreshAndWait()

        XCTAssertEqual(loaded?.doge, "120,50 DOGE")
    }

    func testTotalIsAlsoInDollars() async {
        await refreshAndWait()

        XCTAssertEqual(loaded?.usd, "12,05 USD")
    }

    func testEachRowGetsItsBalance() async {
        await refreshAndWait()

        XCTAssertEqual(sut.balance(at: 0), "100,50 DOGE")
        XCTAssertEqual(sut.balance(at: 1), "20,00 DOGE")
        XCTAssertNil(sut.balance(at: 2))
    }

    func testShowsLoadingFirst() {
        sut.refresh()

        guard case .loading = recorder.states.first else { return XCTFail("\(recorder.states)") }
    }

    func testNoAddressesHidesThePortfolio() async {
        storage.stored = []

        sut.refresh()

        guard case .hidden = recorder.states.last else { return XCTFail("\(recorder.states)") }
        XCTAssertEqual(meter.total, 0)
    }

    func testRequestsAreLimited() async {
        storage.stored = (0..<8).map { TrackedAddress(address: "D\($0)", name: "\($0)") }
        balances = Dictionary(uniqueKeysWithValues: (0..<8).map { ("D\($0)", "1") })

        await refreshAndWait()

        XCTAssertEqual(loaded?.doge, "8,00 DOGE")
        XCTAssertEqual(meter.total, 8)
        XCTAssertLessThanOrEqual(meter.peak, PortfolioViewModelImpl.maxParallelRequests)
    }

    func testBalancesAreKeptForAWhile() async {
        await refreshAndWait()
        clock.advance(by: 30)
        await refreshAndWait()

        XCTAssertEqual(meter.total, 2)
        XCTAssertEqual(loaded?.doge, "120,50 DOGE")
    }

    func testOldBalancesAreLoadedAgain() async {
        await refreshAndWait()
        clock.advance(by: 61)
        balances[TestData.address] = "1"
        await refreshAndWait()

        XCTAssertEqual(meter.total, 4)
        XCTAssertEqual(loaded?.doge, "21,00 DOGE")
    }

    func testDeletedAddressLeavesTheTotalWithoutRequests() async {
        await refreshAndWait()
        storage.stored.removeFirst()
        await refreshAndWait()

        XCTAssertEqual(meter.total, 2)
        XCTAssertEqual(loaded?.doge, "20,00 DOGE")
    }

    func testFailedAddressIsLeftOutAndSaid() async {
        balances[TestData.other] = nil

        await refreshAndWait()

        XCTAssertEqual(loaded?.doge, "100,50 DOGE")
        XCTAssertEqual(loaded?.note, "Without 1 address that could not be loaded")
        XCTAssertNil(sut.balance(at: 1))
    }

    func testNothingLoadedFails() async {
        balances = [:]

        await refreshAndWait()

        guard case .failed = recorder.states.last else { return XCTFail("\(recorder.states)") }
    }

    func testUnknownPriceShowsOnlyDoge() async {
        price.price = { nil }

        await refreshAndWait()

        XCTAssertEqual(loaded?.doge, "120,50 DOGE")
        XCTAssertNil(loaded?.usd)
    }

    func testPriceFailureShowsOnlyDoge() async {
        price.price = { throw NetworkError.timeout }

        await refreshAndWait()

        XCTAssertEqual(loaded?.doge, "120,50 DOGE")
        XCTAssertNil(loaded?.usd)
    }

    func testPortfolioIsReadAloudAsOne() async {
        await refreshAndWait()

        XCTAssertEqual(loaded?.accessibilityLabel, "Portfolio: 120,50 DOGE, 12,05 USD")
    }
}

enum PortfolioTestData {
    static func address(_ address: String, balance: String) -> AddressModel {
        let json = #"""
        {"address":"\#(address)","label":null,"page":1,
         "summary":{"txs_sent":0,"txs_received":1,"txs_total":1,"confirmed_balance":"\#(balance)",
                    "unconfirmed_balance":"0","confirmed_received":"\#(balance)"},
         "transactions":[]}
        """#
        return try! JSONDecoder().decode(AddressModel.self, from: Data(json.utf8))
    }
}
