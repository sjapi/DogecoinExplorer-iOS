//
//  AddressInfoViewModelUnitTests.swift
//  DogecoinExplorerUnitTests
//

import XCTest
@testable import DogecoinExplorer

/// A network whose answers each test chooses.
final class FakeNetworkManager: NetworkManager, @unchecked Sendable {
    var balance: (String) async throws -> BalanceModel = { _ in TestData.balance("1") }
    var count: (String) async throws -> TransactionsCountModel = { _ in TestData.count(0) }
    var page: (String, Int) async throws -> [TransactionInfoModel] = { _, _ in [] }

    private let lock = NSLock()
    private var _requestedPages: [Int] = []
    var requestedPages: [Int] { lock.withLock { _requestedPages } }

    func loadBalance(for address: String) async throws -> BalanceModel {
        try await balance(address)
    }

    func loadTransactionsCount(for address: String) async throws -> TransactionsCountModel {
        try await count(address)
    }

    func loadDetailedTransactionsPage(for address: String, page: Int) async throws -> [TransactionInfoModel] {
        lock.withLock { _requestedPages.append(page) }
        return try await self.page(address, page)
    }
}

enum TestData {
    static let address = "DH5yaieqoZN36fDVciNyRueRGvGLR3mr7L"
    static let other = "D7JeqAsJ9Vie3VnpticCJ2N9s2RJQQjgiG"

    static func balance(_ value: String) -> BalanceModel {
        BalanceModel(balance: value, confirmed: value, unconfirmed: "0", success: 1)
    }

    static func count(_ total: Int) -> TransactionsCountModel {
        TransactionsCountModel(info: .init(sent: 0, received: total, total: total), success: 1)
    }

    /// A transaction moving `inputs` from and `outputs` to the given addresses.
    static func transaction(_ hash: String, time: Int? = 1_700_000_000,
                            inputs: [(String, String)] = [], outputs: [(String, String)] = []) -> TransactionInfoModel {
        let ins = inputs.map { #"{"address":"\#($0.0)","value":"\#($0.1)"}"# }.joined(separator: ",")
        let outs = outputs.map { #"{"address":"\#($0.0)","value":"\#($0.1)"}"# }.joined(separator: ",")
        let timeField = time.map { #""time":\#($0),"# } ?? ""
        let json = #"{"transaction":{"hash":"\#(hash)",\#(timeField)"inputs":[\#(ins)],"outputs":[\#(outs)]}}"#
        return try! JSONDecoder().decode(TransactionInfoModel.self, from: Data(json.utf8))
    }

    static func transactions(_ range: Range<Int>, time: (Int) -> Int = { 1_700_000_000 - $0 }) -> [TransactionInfoModel] {
        range.map { transaction("h\($0)", time: time($0), outputs: [(address, "1")]) }
    }
}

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

    private func makeViewModel(total: Int, firstPage: [TransactionInfoModel]) -> AddressInfoViewModelImpl {
        let model = AddressInfoModel(
            address: TestData.address,
            balanceModel: TestData.balance("10"),
            transactionsCountModel: TestData.count(total),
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

        XCTAssertEqual(hashes, ["unconfirmed".shorten(prefix: 6, suffix: 6), "new".shorten(prefix: 6, suffix: 6), "old".shorten(prefix: 6, suffix: 6)])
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
        network.balance = { _ in TestData.balance("25") }
        network.count = { _ in TestData.count(11) }
        network.page = { _, _ in TestData.transactions(0..<10) }

        sut.refresh()
        await waitUntil { recorder.states.contains { if case .refreshed = $0 { return true } else { return false } } }

        XCTAssertEqual(network.requestedPages, [1])
        XCTAssertEqual(sut.formattedBalance, "25,00 DOGE")
        XCTAssertEqual(sut.totalTransactionsCount, "11")
        XCTAssertFalse(sut.allTransactionsLoaded)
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
