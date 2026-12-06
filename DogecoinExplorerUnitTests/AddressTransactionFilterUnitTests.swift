//
//  AddressTransactionFilterUnitTests.swift
//  DogecoinExplorerUnitTests
//

import XCTest
@testable import DogecoinExplorer

@MainActor
final class AddressTransactionFilterUnitTests: XCTestCase {
    private let me = TestData.address
    private let other = TestData.other
    private var network: FakeNetworkManager!

    override func setUp() async throws {
        try await super.setUp()
        network = FakeNetworkManager()
    }

    private func received(_ hash: String, time: Int, confirmations: Int = 100) -> TransactionInfoModel {
        TestData.transaction(hash, time: time, confirmations: confirmations, inputs: [(other, "5")], outputs: [(me, "4")])
    }

    private func sent(_ hash: String, time: Int, confirmations: Int = 100) -> TransactionInfoModel {
        TestData.transaction(hash, time: time, confirmations: confirmations, inputs: [(me, "5")], outputs: [(other, "4")])
    }

    private func makeViewModel(total: Int, firstPage: [TransactionInfoModel]) -> AddressInfoViewModelImpl {
        let model = AddressInfoModel(address: me, summary: TestData.summary(balance: "10", total: total),
                                     page: 1, loadedTransactions: firstPage)
        let sut = AddressInfoViewModelImpl(networkManager: network, storageManager: FakeStorageManager(), model: model)
        sut.viewDidLoad()
        return sut
    }

    private func hashes(_ sut: AddressInfoViewModelImpl) -> [String] {
        (0..<sut.numberOfLoadedTransactions).map { sut.getViewModelForTransaction(at: IndexPath(row: $0, section: 0)).hash }
    }

    private func short(_ hashes: String...) -> [String] {
        hashes.map { $0.shorten(prefix: 6, suffix: 6) }
    }

    private lazy var mixed: [TransactionInfoModel] = [
        received("r1", time: 500, confirmations: 0),
        sent("s1", time: 400, confirmations: 3),
        received("r2", time: 300),
        sent("s2", time: 200),
    ]

    func testEachFilterShowsItsTransactions() {
        let sut = makeViewModel(total: 4, firstPage: mixed)
        XCTAssertEqual(sut.selectedFilter, .all)
        XCTAssertEqual(hashes(sut), short("r1", "s1", "r2", "s2"))

        sut.selectFilter(.received)
        XCTAssertEqual(hashes(sut), short("r1", "r2"))

        sut.selectFilter(.sent)
        XCTAssertEqual(hashes(sut), short("s1", "s2"))

        sut.selectFilter(.pending)
        XCTAssertEqual(hashes(sut), short("r1"))

        sut.selectFilter(.all)
        XCTAssertEqual(sut.numberOfLoadedTransactions, 4)
    }

    func testChangingTheFilterReloadsTheList() {
        let sut = makeViewModel(total: 4, firstPage: mixed)
        let recorder = StateRecorder(sut.observableViewState)

        sut.selectFilter(.sent)

        XCTAssertTrue(recorder.states.contains { if case .filtered = $0 { true } else { false } })
    }

    func testSelectingARowOpensTheFilteredTransaction() {
        let sut = makeViewModel(total: 4, firstPage: mixed)
        let recorder = StateRecorder(sut.observableViewState)
        sut.selectFilter(.sent)

        sut.didSelectTransaction(at: IndexPath(row: 1, section: 0))

        guard case .push(let model) = recorder.states.last else { return XCTFail("nothing pushed") }
        XCTAssertEqual(model.transaction.hash, "s2")
    }

    func testRowsShowTheirConfirmationState() {
        let sut = makeViewModel(total: 4, firstPage: mixed)
        let badges = (0..<4).map { sut.getViewModelForTransaction(at: IndexPath(row: $0, section: 0)).badge }
        XCTAssertEqual(badges, ["Pending", "3/6 confirmations", nil, nil])
    }

    func testLoadMoreStillPagesTheAPIWithAFilter() async {
        let firstPage = (0..<10).map { received("r\($0)", time: 1000 - $0) }
        let sut = makeViewModel(total: 20, firstPage: firstPage)
        let recorder = StateRecorder(sut.observableViewState)
        sut.selectFilter(.sent)
        XCTAssertEqual(sut.numberOfLoadedTransactions, 0)
        network.page = { _, _ in [self.sent("s1", time: 900), self.received("r10", time: 899)] }

        sut.loadMoreTransactions()
        await waitUntil { recorder.states.contains { if case .finishLoadTransactions = $0 { true } else { false } } }

        XCTAssertEqual(network.requestedPages, [2])
        XCTAssertEqual(sut.selectedFilter, .sent)
        XCTAssertEqual(hashes(sut), short("s1"))
        sut.selectFilter(.all)
        XCTAssertEqual(sut.numberOfLoadedTransactions, 12)
    }

    func testTitleSaysWhenAFilterHasNothingLoaded() {
        let sut = makeViewModel(total: 4, firstPage: [received("r", time: 1)])
        XCTAssertEqual(sut.transactionsTitle, "Transactions")
        sut.selectFilter(.sent)
        XCTAssertEqual(sut.transactionsTitle, "No sent transactions loaded")
        sut.selectFilter(.pending)
        XCTAssertEqual(sut.transactionsTitle, "No pending transactions loaded")
        XCTAssertEqual(makeViewModel(total: 0, firstPage: []).transactionsTitle, "No transactions yet")
    }

    func testFilterTitles() {
        XCTAssertEqual(TransactionFilter.allCases.map(\.title), ["All", "Received", "Sent", "Pending"])
    }
}
