//
//  AddressBalanceUnitTests.swift
//  DogecoinExplorerUnitTests
//

import XCTest
@testable import DogecoinExplorer

final class BalanceHistoryUnitTests: XCTestCase {
    private func change(_ time: Int?, _ value: String) -> BalanceHistory.Change {
        BalanceHistory.Change(time: time, amount: Decimal(string: value)!)
    }

    func testBalanceIsWalkedBackFromTheCurrentOne() {
        // newest first: +5 at 300, -2 at 200, +7 at 100; the balance now is 10
        let history = BalanceHistory(balance: 10, changes: [change(300, "5"), change(200, "-2"), change(100, "7")],
                                     totalTransactions: 3, isComplete: true, now: 400)

        XCTAssertEqual(history.points.map(\.time), [99, 100, 200, 300, 400])
        XCTAssertEqual(history.points.map(\.balance), [0, 7, 5, 10, 10])
    }

    func testAmountsStayExact() {
        let history = BalanceHistory(balance: Decimal(string: "0.3")!, changes: [change(2, "0.2"), change(1, "0.1")],
                                     totalTransactions: 2, isComplete: true, now: 3)

        XCTAssertEqual(history.points.first?.balance, 0)
    }

    func testUnconfirmedTransactionCountsAsNow() {
        let history = BalanceHistory(balance: 3, changes: [change(nil, "1"), change(100, "2")],
                                     totalTransactions: 2, isComplete: true, now: 500)

        XCTAssertEqual(history.points.map(\.time), [99, 100, 500, 500])
        XCTAssertEqual(history.points.map(\.balance), [0, 2, 3, 3])
    }

    func testNoTransactionsIsNothingToDraw() {
        let history = BalanceHistory(balance: 0, changes: [], totalTransactions: 0, isComplete: true, now: 500)

        XCTAssertFalse(history.canBeDrawn)
    }

    func testCompleteHistorySaysSo() {
        let history = BalanceHistory(balance: 10, changes: [change(300, "10")], totalTransactions: 1, isComplete: true,
                                     now: 400)

        XCTAssertEqual(history.caption, "All 1 transactions")
    }

    func testPartialHistoryIsHonest() {
        let time = 1_700_000_000
        let history = BalanceHistory(balance: 10, changes: [change(time, "10")], totalTransactions: 1234,
                                     isComplete: false, now: time + 10)

        XCTAssertEqual(history.caption,
                       "Only the last 1 of 1 234 transactions, since \(time.formatUnixTime(style: .shorten)). Load more to go further back")
    }
}

@MainActor
final class AddressBalanceUSDUnitTests: XCTestCase {
    private var network: FakeNetworkManager!
    private var price: FakePriceService!
    private var recorder: StateRecorder<AddressInfoViewState>!

    override func setUp() async throws {
        try await super.setUp()
        network = FakeNetworkManager()
        price = FakePriceService()
    }

    private func makeViewModel(balance: String, transactions: [TransactionInfoModel] = [], total: Int = 0,
                               priceService: PriceService?) -> AddressInfoViewModelImpl {
        let model = AddressInfoModel(address: TestData.address, summary: TestData.summary(balance: balance, total: total),
                                     page: 1, loadedTransactions: transactions)
        let sut = AddressInfoViewModelImpl(networkManager: network, storageManager: FakeStorageManager(), model: model,
                                           priceService: priceService)
        recorder = StateRecorder(sut.observableViewState)
        return sut
    }

    private var priceLoaded: Bool {
        recorder.states.contains { if case .priceLoaded = $0 { return true } else { return false } }
    }

    func testBalanceIsAlsoInDollars() async {
        price.price = { Decimal(string: "0.0496") }
        let sut = makeViewModel(balance: "62235.38467666", priceService: price)

        sut.viewDidLoad()
        await waitUntil { self.priceLoaded }

        XCTAssertEqual(sut.formattedBalanceUSD, "≈ 3 086,88 USD")
    }

    func testNoDollarsBeforeThePrice() {
        let sut = makeViewModel(balance: "1", priceService: price)

        XCTAssertNil(sut.formattedBalanceUSD)
    }

    func testUnknownPriceShowsNoDollars() async throws {
        price.price = { nil }
        let sut = makeViewModel(balance: "1", priceService: price)

        sut.viewDidLoad()
        try await Task.sleep(nanoseconds: 50_000_000)

        XCTAssertNil(sut.formattedBalanceUSD)
        XCTAssertFalse(priceLoaded)
    }

    func testWithoutPriceServiceNothingIsAsked() {
        let sut = makeViewModel(balance: "1", priceService: nil)

        sut.viewDidLoad()

        XCTAssertNil(sut.formattedBalanceUSD)
    }

    func testHistoryComesFromTheLoadedTransactions() {
        let transactions = [
            TestData.transaction("b", time: 200, inputs: [(TestData.address, "3")], outputs: [(TestData.other, "3")]),
            TestData.transaction("a", time: 100, outputs: [(TestData.address, "13")]),
        ]
        let sut = makeViewModel(balance: "10", transactions: transactions, total: 2, priceService: nil)

        let history = sut.balanceHistory

        XCTAssertEqual(history.points.map(\.balance), [0, 13, 10, 10])
        XCTAssertEqual(history.points.prefix(3).map(\.time), [99, 100, 200])
        XCTAssertTrue(history.isComplete)
    }

    func testHistoryOfAPartlyLoadedAddressIsPartial() {
        let sut = makeViewModel(balance: "10", transactions: TestData.transactions(0..<10), total: 25, priceService: nil)

        XCTAssertFalse(sut.balanceHistory.isComplete)
        XCTAssertEqual(sut.balanceHistory.totalTransactions, 25)
    }
}
