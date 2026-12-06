//
//  AddressInfoViewModelUnitTests.swift
//  DogecoinExplorerUnitTests
//

import XCTest
@testable import DogecoinExplorer

/// Everything a view model's Observable sent.
final class StateRecorder<State> {
    private(set) var states: [State] = []

    init(_ observable: Observable<State>) {
        observable.bind { [weak self] in self?.states.append($0) }
    }
}

/// Lets the main actor run until `condition` holds.
@MainActor
func waitUntil(timeout: TimeInterval = 2, file: StaticString = #filePath, line: UInt = #line,
               _ condition: () -> Bool) async {
    let deadline = Date().addingTimeInterval(timeout)
    while !condition() {
        if Date() > deadline {
            XCTFail("condition not met in \(timeout) s", file: file, line: line)
            return
        }
        try? await Task.sleep(nanoseconds: 10_000_000)
    }
}

@MainActor
final class AddressInfoViewModelUnitTests: XCTestCase {
    private var network: FakeNetworkManager!
    private var storage: FakeStorageManager!

    override func setUp() async throws {
        try await super.setUp()
        network = FakeNetworkManager()
        storage = FakeStorageManager()
    }

    // MARK: - Tracking
    func testStoppingTrackingForgetsTheAddressAndSaysSo() {
        storage = FakeStorageManager([TrackedAddress(address: TestData.address, name: "Mine")])
        let sut = makeViewModel(total: 0, firstPage: [])
        let recorder = StateRecorder(sut.observableViewState)

        sut.deleteTracking()

        let messages = recorder.states.compactMap { if case .message(let text) = $0 { return text } else { return nil } }
        XCTAssertEqual(messages, ["The address was successfully deleted"])
        XCTAssertFalse(sut.isTracked)
    }

    private func makeViewModel(total: Int, firstPage: [TransactionInfoModel]) -> AddressInfoViewModelImpl {
        let model = AddressInfoModel(
            address: TestData.address,
            summary: TestData.summary(balance: "10", total: total),
            page: 1,
            loadedTransactions: firstPage
        )
        return AddressInfoViewModelImpl(networkManager: network, storageManager: storage, model: model)
    }

    private func messages(_ recorder: StateRecorder<AddressInfoViewState>) -> [String] {
        recorder.states.compactMap { if case .message(let text) = $0 { return text } else { return nil } }
    }

    private func finished(_ recorder: StateRecorder<AddressInfoViewState>) -> Int {
        recorder.states.filter { if case .finishLoadTransactions = $0 { return true } else { return false } }.count
    }

    private func allLoaded(_ recorder: StateRecorder<AddressInfoViewState>) -> Bool {
        recorder.states.contains { if case .allTransactionsLoaded = $0 { return true } else { return false } }
    }

    // MARK: - Balance change of a transaction
    func testAmountsThatCancelOutAreNotShownAsSent() {
        // in Double, -0.1 - 0.2 + 0.3 is -5.55e-17: below zero
        let tx = TestData.transaction("t", inputs: [(TestData.address, "0.1"), (TestData.address, "0.2")],
                                      outputs: [(TestData.address, "0.3")])
        let sut = makeViewModel(total: 1, firstPage: [tx])
        sut.viewDidLoad()

        let cell = sut.getViewModelForTransaction(at: IndexPath(row: 0, section: 0))

        XCTAssertEqual(cell.style, .received)
        XCTAssertEqual(cell.value, "+0,00 DOGE")
    }

    func testSentAmountIsExact() {
        let tx = TestData.transaction("t", inputs: [(TestData.address, "100.00000001")],
                                      outputs: [(TestData.other, "99.9"), (TestData.address, "0.00000001")])
        let sut = makeViewModel(total: 1, firstPage: [tx])
        sut.viewDidLoad()

        let cell = sut.getViewModelForTransaction(at: IndexPath(row: 0, section: 0))

        XCTAssertEqual(cell.style, .sent)
        XCTAssertEqual(cell.value, "-100,00 DOGE")
    }

    // MARK: - Order
    func testNewestFirstAndUnconfirmedOnTop() {
        let sut = makeViewModel(total: 3, firstPage: [
            TestData.transaction("old", time: 100),
            TestData.transaction("unconfirmed", time: nil),
            TestData.transaction("new", time: 200),
        ])
        sut.viewDidLoad()

        let hashes = (0..<3).map { sut.getViewModelForTransaction(at: IndexPath(row: $0, section: 0)).hash }

        XCTAssertEqual(hashes, ["unconfirmed", "new", "old"])
    }

    // MARK: - Pages
    func testNextPageSkipsTransactionsAlreadyShown() async {
        let sut = makeViewModel(total: 30, firstPage: TestData.transactions(0..<10))
        let recorder = StateRecorder(sut.observableViewState)
        sut.viewDidLoad()
        // a new transaction arrived: page 2 now starts with the last one of page 1
        network.page = { _, _ in TestData.transactions(9..<19) }

        sut.loadMoreTransactions()
        await waitUntil { self.finished(recorder) == 1 }

        XCTAssertEqual(network.requestedPages, [2])
        XCTAssertEqual(sut.numberOfLoadedTransactions, 19)

        network.page = { _, _ in TestData.transactions(19..<29) }
        sut.loadMoreTransactions()
        await waitUntil { self.finished(recorder) == 2 }

        XCTAssertEqual(network.requestedPages, [2, 3])
        XCTAssertEqual(sut.numberOfLoadedTransactions, 29)
    }

    func testEmptyPageMeansEverythingIsLoaded() async {
        let sut = makeViewModel(total: 100, firstPage: TestData.transactions(0..<10))
        let recorder = StateRecorder(sut.observableViewState)
        sut.viewDidLoad()
        network.page = { _, _ in [] }

        sut.loadMoreTransactions()
        await waitUntil { self.finished(recorder) == 1 }

        XCTAssertTrue(allLoaded(recorder))
    }

    func testPagePastTheEndMeansEverythingIsLoaded() async {
        // the API answers any page past the end with the last page again
        let sut = makeViewModel(total: 100, firstPage: TestData.transactions(0..<10))
        let recorder = StateRecorder(sut.observableViewState)
        sut.viewDidLoad()
        network.page = { _, _ in TestData.transactions(0..<10) }
        network.answeredPage = { _ in 1 }

        sut.loadMoreTransactions()
        await waitUntil { self.finished(recorder) == 1 }

        XCTAssertTrue(allLoaded(recorder))
        XCTAssertEqual(sut.numberOfLoadedTransactions, 10)
    }

    func testSecondTapWhileLoadingIsIgnored() async {
        let sut = makeViewModel(total: 30, firstPage: TestData.transactions(0..<10))
        let recorder = StateRecorder(sut.observableViewState)
        sut.viewDidLoad()
        network.page = { _, _ in
            try await Task.sleep(nanoseconds: 100_000_000)
            return TestData.transactions(10..<20)
        }

        sut.loadMoreTransactions()
        sut.loadMoreTransactions()
        await waitUntil { self.finished(recorder) >= 1 }
        try? await Task.sleep(nanoseconds: 200_000_000)

        XCTAssertEqual(network.requestedPages, [2])
        XCTAssertEqual(sut.numberOfLoadedTransactions, 20)
    }

    func testClosingTheScreenCancelsTheLoad() async {
        let cancelled = Flag()
        network.page = { _, _ in
            do {
                try await Task.sleep(nanoseconds: 5_000_000_000)
            } catch {
                cancelled.set()
                throw error
            }
            return []
        }
        weak var weakViewModel: AddressInfoViewModelImpl?
        do {
            let sut = makeViewModel(total: 30, firstPage: TestData.transactions(0..<10))
            weakViewModel = sut
            sut.viewDidLoad()
            sut.loadMoreTransactions()
            try? await Task.sleep(nanoseconds: 50_000_000)
        }

        await waitUntil { weakViewModel == nil && cancelled.isSet }
    }

    func testFailedLoadShowsTheNetworkErrorText() async {
        let sut = makeViewModel(total: 30, firstPage: TestData.transactions(0..<10))
        let recorder = StateRecorder(sut.observableViewState)
        sut.viewDidLoad()
        network.page = { _, _ in throw NetworkError.httpError(statusCode: 500) }

        sut.loadMoreTransactions()
        await waitUntil { self.finished(recorder) == 1 }

        XCTAssertEqual(messages(recorder), ["Http error status code: 500"])
    }

    // MARK: - Pull to refresh
    func testRefreshReloadsTheAddress() async {
        let sut = makeViewModel(total: 10, firstPage: TestData.transactions(0..<10))
        let recorder = StateRecorder(sut.observableViewState)
        sut.viewDidLoad()
        network.summary = { _ in TestData.summary(balance: "25", total: 1488) }
        network.page = { _, _ in TestData.transactions(0..<10) }

        sut.refresh()
        await waitUntil { recorder.states.contains { if case .refreshed = $0 { return true } else { return false } } }

        XCTAssertEqual(network.requestedPages, [1])
        XCTAssertEqual(sut.formattedBalance, "25,00 DOGE")
        XCTAssertEqual(sut.totalTransactionsCount, "1 488")
        XCTAssertFalse(sut.allTransactionsLoaded)
    }

    func testBalanceIncludesUnconfirmedAmount() {
        let model = AddressInfoModel(address: TestData.address,
                                     summary: TestData.summary(balance: "10", unconfirmed: "-2.5", total: 1),
                                     page: 1, loadedTransactions: [])
        let sut = AddressInfoViewModelImpl(networkManager: network, storageManager: storage, model: model)

        XCTAssertEqual(sut.formattedBalance, "7,50 DOGE")
    }

    // MARK: - Storage
    func testFailedSaveIsNotReportedAsTracked() {
        let sut = makeViewModel(total: 0, firstPage: [])
        let recorder = StateRecorder(sut.observableViewState)
        storage.failWrites = true

        sut.startTracking(name: "Mine")

        XCTAssertEqual(messages(recorder), ["Could not save the change"])
        XCTAssertFalse(recorder.states.contains { if case .becomeTracked = $0 { return true } else { return false } })
    }
}

final class Flag: @unchecked Sendable {
    private let lock = NSLock()
    private var value = false
    func set() { lock.lock(); value = true; lock.unlock() }
    var isSet: Bool { lock.lock(); defer { lock.unlock() }; return value }
}
