//
//  RichListViewModelUnitTests.swift
//  DogecoinExplorerUnitTests
//

import XCTest
@testable import DogecoinExplorer

@MainActor
final class RichListViewModelUnitTests: XCTestCase {
    private var network: FakeNetworkManager!
    private var sut: RichListViewModelImpl!
    private var recorder: StateRecorder<RichListViewState>!

    override func setUp() async throws {
        try await super.setUp()
        network = FakeNetworkManager()
        network.richList = { _ in v3Fixture("v3-richlist") }
        sut = RichListViewModelImpl(networkManager: network)
        recorder = StateRecorder(sut.observableViewState)
    }

    /// Page `page` of `pages`, two rows a page, ranked from 1.
    private func page(_ page: Int, of pages: Int) -> RichListModel {
        let fixture: RichListModel = v3Fixture("v3-richlist")
        let rows = fixture.rows.enumerated().map { offset, row in
            RichListModel.Row(rank: (page - 1) * 2 + offset + 1, address: row.address, balance: row.balance,
                              shareOfSupply: row.shareOfSupply, txCount: row.txCount, received: row.received, sent: row.sent,
                              firstSeen: row.firstSeen, lastSeen: row.lastSeen, delta24h: row.delta24h, delta7d: row.delta7d,
                              label: row.label)
        }
        return RichListModel(height: fixture.height, time: fixture.time, supply: fixture.supply, page: page,
                             totalRows: pages * 2, rows: rows)
    }

    private func count(_ match: (RichListViewState) -> Bool) -> Int {
        recorder.states.filter(match).count
    }

    private var loadedCount: Int { count { if case .loaded = $0 { true } else { false } } }
    private var allLoadedCount: Int { count { if case .allRowsLoaded = $0 { true } else { false } } }
    private var messages: [String] {
        recorder.states.compactMap { if case .message(let text) = $0 { text } else { nil } }
    }

    // MARK: - First page
    func testFirstPageRows() async {
        sut.viewDidLoad()
        guard case .loading = recorder.states.first else { return XCTFail("\(recorder.states)") }
        await waitUntil { self.loadedCount == 1 }

        XCTAssertEqual(sut.title, "Rich list")
        // numbers do not break across lines
        XCTAssertEqual(sut.subtitle, "The 1\u{00A0}000 richest addresses at block 6\u{00A0}487\u{00A0}390")
        XCTAssertEqual(sut.rows.count, 2)
        XCTAssertEqual(sut.rows[0], RichListRow(
            rank: "#1",
            name: "DEgDVF…s1pMke",
            balance: "27 164 003 668,40 DOGE",
            share: "17,30 %",
            accessibilityLabel: "Rank 1, DEgDVFa2DoW1533dxeDVdTxQFhMzs1pMke, 27 164 003 668,40 DOGE, 17,30 % of the supply",
            isSelectable: true,
            nameIsAddress: true
        ))
    }

    func testLabelAndNonStandardScript() async {
        let fixture: RichListModel = v3Fixture("v3-richlist")
        let row = fixture.rows[0]
        func copy(address: String?, label: String?) -> RichListModel.Row {
            .init(rank: row.rank, address: address, balance: row.balance, shareOfSupply: row.shareOfSupply, txCount: row.txCount,
                  received: row.received, sent: row.sent, firstSeen: nil, lastSeen: nil, delta24h: nil, delta7d: nil, label: label)
        }
        network.richList = { _ in
            RichListModel(height: fixture.height, time: fixture.time, supply: fixture.supply, page: 1, totalRows: 2,
                          rows: [copy(address: row.address, label: "Robinhood"), copy(address: nil, label: nil)])
        }
        sut.viewDidLoad()
        await waitUntil { self.loadedCount == 1 }

        XCTAssertEqual(sut.rows[0].name, "Robinhood")
        XCTAssertEqual(sut.rows[0].accessibilityLabel,
                       "Rank 1, Robinhood, DEgDVFa2DoW1533dxeDVdTxQFhMzs1pMke, 27 164 003 668,40 DOGE, 17,30 % of the supply")
        XCTAssertEqual(sut.rows[1].name, "Non-standard script")
        XCTAssertFalse(sut.rows[1].isSelectable)
    }

    func testFailedFirstPageShowsTheError() async {
        network.richList = { _ in throw NetworkError.noConnection }
        sut.viewDidLoad()

        await waitUntil { self.recorder.states.contains { if case .failed = $0 { true } else { false } } }
        guard case .failed(let message) = recorder.states.last else { return XCTFail("\(recorder.states)") }
        XCTAssertEqual(message, "No internet connection")
        XCTAssertTrue(sut.rows.isEmpty)
    }

    // MARK: - More pages
    func testLoadMoreAppendsTheNextPageUntilTheLast() async {
        var askedPages: [Int] = []
        network.richList = { page in
            askedPages.append(page)
            return self.page(page, of: 2)
        }
        sut.viewDidLoad()
        await waitUntil { self.loadedCount == 1 }
        XCTAssertFalse(sut.allRowsLoaded)

        sut.loadMore()
        await waitUntil { self.allLoadedCount == 1 }

        XCTAssertEqual(askedPages, [1, 2])
        XCTAssertEqual(sut.rows.map(\.rank), ["#1", "#2", "#3", "#4"])
        XCTAssertTrue(sut.allRowsLoaded)
        XCTAssertTrue(recorder.states.contains { if case .startLoadMore = $0 { true } else { false } })
        XCTAssertTrue(recorder.states.contains { if case .finishLoadMore = $0 { true } else { false } })
    }

    func testOnePageListIsCompleteAtOnce() async {
        network.richList = { _ in self.page(1, of: 1) }
        sut.viewDidLoad()

        await waitUntil { self.allLoadedCount == 1 }
        XCTAssertTrue(sut.allRowsLoaded)
    }

    func testFailedLoadMoreKeepsTheRowsAndSaysWhy() async {
        network.richList = { page in
            if page == 2 { throw NetworkError.timeout }
            return self.page(page, of: 3)
        }
        sut.viewDidLoad()
        await waitUntil { self.loadedCount == 1 }

        sut.loadMore()
        await waitUntil { !self.messages.isEmpty }

        XCTAssertEqual(messages, ["The server takes too long to answer"])
        XCTAssertEqual(sut.rows.count, 2)
        XCTAssertEqual(recorder.states.last.map { if case .finishLoadMore = $0 { true } else { false } }, true)
    }

    func testLoadMoreTwiceAsksOnce() async {
        let calls = CallCounter()
        network.richList = { page in
            calls.increment()
            try await Task.sleep(for: .milliseconds(50))
            return self.page(page, of: 3)
        }
        sut.viewDidLoad()
        await waitUntil { self.loadedCount == 1 }

        sut.loadMore()
        sut.loadMore()
        await waitUntil { self.sut.rows.count == 4 }
        try? await Task.sleep(for: .milliseconds(100))

        XCTAssertEqual(calls.count, 2)
    }

    // MARK: - Open an address
    func testSelectingARowOpensTheAddress() async {
        var asked: [String] = []
        network.summary = { address in
            asked.append(address)
            return TestData.summary(balance: "27164003668.40032381", total: 365)
        }
        sut.viewDidLoad()
        await waitUntil { self.loadedCount == 1 }

        sut.didSelectRow(at: 1)

        await waitUntil { self.recorder.states.contains { if case .push = $0 { true } else { false } } }
        XCTAssertEqual(asked, ["D8ZEVbgf4yPs3MK8dMJJ7PpSyBKsbd66TX"])
        let pushed = recorder.states.compactMap { if case .push(let model) = $0 { model } else { nil } }
        XCTAssertEqual(pushed.map(\.address), ["D8ZEVbgf4yPs3MK8dMJJ7PpSyBKsbd66TX"])
        guard case .finishLoader = recorder.states.last else { return XCTFail("\(recorder.states)") }
    }

    func testFailedAddressSaysWhy() async {
        network.summary = { _ in throw NetworkError.timeout }
        sut.viewDidLoad()
        await waitUntil { self.loadedCount == 1 }

        sut.didSelectRow(at: 0)

        await waitUntil { !self.messages.isEmpty }
        XCTAssertEqual(messages, ["The server takes too long to answer"])
    }
}
