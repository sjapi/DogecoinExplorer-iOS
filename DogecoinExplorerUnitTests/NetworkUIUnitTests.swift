//
//  NetworkUIUnitTests.swift
//  DogecoinExplorerUnitTests
//

import XCTest
@testable import DogecoinExplorer

@MainActor
private final class NetworkViewModelMock: NetworkViewModel {
    var observableViewState: Observable<NetworkViewState> = .init(value: .initial)
    let title = "Network"
    var cards: [NetworkCard] = []
    var blocks: [LatestBlockRow] = []
    var calls: [String] = []
    func viewDidLoad() { calls.append("viewDidLoad") }
    func viewWillAppear() { calls.append("viewWillAppear") }
    func viewDidDisappear() { calls.append("viewDidDisappear") }
    func refresh() { calls.append("refresh") }
    func didSelectBlock(at index: Int) { calls.append("block \(index)") }
    func didTapRichList() { calls.append("richList") }
    func didTapCharts() { calls.append("charts") }
}

@MainActor
private func allSubviews(of view: UIView) -> [UIView] {
    view.subviews + view.subviews.flatMap { allSubviews(of: $0) }
}

@MainActor
private func texts(in view: UIView) -> [String] {
    allSubviews(of: view).compactMap { ($0 as? UILabel)?.text }
}

@MainActor
final class NetworkUIUnitTests: XCTestCase {
    private var viewModel: NetworkViewModelMock!
    private var sut: NetworkViewController!

    private let summary = NetworkCard(title: "Network", style: .highlighted, rows: [
        .init(title: "Block height", value: "6 487 390"),
        .init(title: "Hashrate", value: "2,19 PH/s"),
    ])
    private let fees = NetworkCard(title: "Fees", style: .plain, rows: [.init(title: "Median rate", value: "0,3134 DOGE/kB")])
    private let block = LatestBlockRow(height: "6 487 390", age: "1 min ago", details: "6 txs · 2,6 kB", miner: "Mining-Dutch",
                                       accessibilityLabel: "Block 6 487 390, 1 min ago, 6 transactions, 2,6 kB, mined by Mining-Dutch")

    override func setUp() async throws {
        try await super.setUp()
        viewModel = NetworkViewModelMock()
        sut = NetworkViewController(viewModel: viewModel)
        sut.loadViewIfNeeded()
    }

    private func load() {
        viewModel.cards = [summary, fees]
        viewModel.blocks = [block, block]
        viewModel.observableViewState.value = .loaded
    }

    private var cardViews: [NetworkCardView] {
        allSubviews(of: sut.view).compactMap { $0 as? NetworkCardView }
    }

    private var blocksTable: UITableView? {
        allSubviews(of: sut.view).compactMap { $0 as? SelfSizedTableView }.first
    }

    // MARK: - Cards
    func testLoadedShowsOneCardPerCard() {
        load()

        XCTAssertEqual(cardViews.count, 2)
        XCTAssertEqual(cardViews.first?.backgroundColor, R.Colors.accent)
        XCTAssertEqual(cardViews.last?.backgroundColor, R.Colors.elementBackground)
        XCTAssertTrue(texts(in: cardViews[0]).contains("6 487 390"))
        XCTAssertTrue(texts(in: cardViews[1]).contains("Median rate"))
    }

    func testLoadedAgainReplacesTheCards() {
        load()
        load()

        XCTAssertEqual(cardViews.count, 2)
    }

    func testCardRowsAreReadAsTitleAndValue() {
        let card = NetworkCardView()
        card.configure(with: summary)

        let rows = allSubviews(of: card).filter(\.isAccessibilityElement)
        XCTAssertEqual(rows.map(\.accessibilityLabel), ["Network", "Block height, 6 487 390", "Hashrate, 2,19 PH/s"])
    }

    func testRowPutsTheValueUnderTheTitleWhenBothDoNotFit() throws {
        let card = NetworkCardView(frame: CGRect(x: 0, y: 0, width: 260, height: 400))
        card.configure(with: NetworkCard(title: "Supply", style: .plain, rows: [
            .init(title: "Per block", value: "1 DOGE"),
            .init(title: "Total supply", value: "157 046 832 859,07 DOGE"),
        ]))
        card.layoutIfNeeded()

        let rows = allSubviews(of: card).compactMap { $0 as? UIStackView }.filter(\.isAccessibilityElement)
        XCTAssertEqual(rows.map(\.axis), [.horizontal, .vertical])
    }

    // MARK: - Blocks
    func testBlocksAreListedAndOpen() throws {
        load()
        let table = try XCTUnwrap(blocksTable)

        XCTAssertEqual(table.numberOfRows(inSection: 0), 2)
        let cell = try XCTUnwrap(table.dataSource?.tableView(table, cellForRowAt: IndexPath(row: 0, section: 0)))
        XCTAssertTrue(cell.isAccessibilityElement)
        XCTAssertEqual(cell.accessibilityLabel, block.accessibilityLabel)
        XCTAssertTrue(cell.accessibilityTraits.contains(.button))
        XCTAssertEqual(Set(texts(in: cell)), ["6 487 390", "1 min ago", "6 txs · 2,6 kB", "Mining-Dutch"])

        table.delegate?.tableView?(table, didSelectRowAt: IndexPath(row: 1, section: 0))
        XCTAssertEqual(viewModel.calls.last, "block 1")
    }

    func testBlockWithoutMinerHidesTheMinerLabel() {
        let cell = LatestBlockCell(style: .default, reuseIdentifier: nil)
        cell.configure(with: LatestBlockRow(height: "1", age: "now", details: "1 txs · 200 B", miner: nil, accessibilityLabel: "Block 1"))

        XCTAssertFalse(texts(in: cell).contains(""))
        XCTAssertEqual(allSubviews(of: cell).compactMap { $0 as? UILabel }.filter { !$0.isHidden }.count, 3)
    }

    // MARK: - Charts and rich list at the top
    private func tile(_ title: String) -> DisclosureRowControl? {
        allSubviews(of: sut.view).compactMap { $0 as? DisclosureRowControl }.first { $0.accessibilityLabel == title }
    }

    func testChartsAndRichListAreTwoTilesSideBySideAboveTheCards() throws {
        load()
        sut.view.frame = CGRect(x: 0, y: 0, width: 393, height: 852)
        sut.view.layoutIfNeeded()
        let charts = try XCTUnwrap(tile("Charts"))
        let richList = try XCTUnwrap(tile("Rich list"))
        let firstCard = try XCTUnwrap(cardViews.first)

        let chartsFrame = charts.convert(charts.bounds, to: sut.view)
        let richListFrame = richList.convert(richList.bounds, to: sut.view)
        XCTAssertEqual(chartsFrame.minY, richListFrame.minY, accuracy: 0.5)
        XCTAssertEqual(chartsFrame.width, richListFrame.width, accuracy: 0.5)
        XCTAssertLessThan(chartsFrame.maxX, richListFrame.minX)
        XCTAssertLessThanOrEqual(chartsFrame.maxY, firstCard.convert(firstCard.bounds, to: sut.view).minY)
        for tile in [charts, richList] {
            XCTAssertTrue(tile.accessibilityTraits.contains(.button))
            XCTAssertEqual(allSubviews(of: tile).filter { $0 is DisclosureChevronView }.count, 1)
        }
    }

    func testTilesGoOneUnderTheOtherWithVeryLargeText() throws {
        load()
        let charts = try XCTUnwrap(tile("Charts"))
        let stack = try XCTUnwrap(charts.superview as? UIStackView)
        XCTAssertEqual(stack.axis, .horizontal)

        sut.traitOverrides.preferredContentSizeCategory = .accessibilityLarge
        sut.view.layoutIfNeeded()

        XCTAssertEqual(stack.axis, .vertical)
    }

    // MARK: - The price opens the charts
    func testPriceRowIsAButtonWithAChevronThatOpensTheCharts() throws {
        viewModel.cards = [NetworkCard(title: "Network", style: .highlighted, rows: [
            .init(title: "Block height", value: "6 487 390"),
            .init(title: "DOGE price", value: "0,049 USD", link: .charts),
        ])]
        viewModel.observableViewState.value = .loaded
        let card = try XCTUnwrap(cardViews.first)
        let controls = allSubviews(of: card).compactMap { $0 as? UIControl }

        XCTAssertEqual(controls.count, 1, "only the price is pressed")
        let price = try XCTUnwrap(controls.first)
        XCTAssertEqual(price.accessibilityLabel, "DOGE price, 0,049 USD")
        XCTAssertTrue(price.accessibilityTraits.contains(.button))
        XCTAssertEqual(price.accessibilityHint, "Opens the charts")
        XCTAssertEqual(allSubviews(of: card).filter { $0 is DisclosureChevronView }.count, 1)

        price.sendActions(for: .touchUpInside)

        XCTAssertEqual(viewModel.calls.last, "charts")
    }

    // MARK: - Rich list
    func testRichListRowIsAnAccessibleButton() throws {
        let row = try XCTUnwrap(allSubviews(of: sut.view).compactMap { $0 as? UIControl }.first { $0.accessibilityLabel == "Rich list" })
        XCTAssertTrue(row.accessibilityTraits.contains(.button))

        row.sendActions(for: .touchUpInside)
        XCTAssertEqual(viewModel.calls.last, "richList")
    }

    // MARK: - States
    func testLifeCycleIsForwarded() {
        sut.viewWillAppear(false)
        sut.viewDidDisappear(false)

        XCTAssertEqual(viewModel.calls, ["viewDidLoad", "viewWillAppear", "viewDidDisappear"])
    }

    func testFailedShowsTheMessageAndLoadedHidesIt() throws {
        viewModel.observableViewState.value = .failed(message: "No internet connection")
        let empty = try XCTUnwrap(allSubviews(of: sut.view).compactMap { $0 as? EmptyView }.first)
        XCTAssertTrue(texts(in: empty).contains("No internet connection"))
        XCTAssertFalse(empty.isHidden)

        load()
        XCTAssertTrue(allSubviews(of: sut.view).compactMap { $0 as? EmptyView }.allSatisfy(\.isHidden))
    }

    func testPullToRefreshAsksTheViewModel() throws {
        let scroll = try XCTUnwrap(allSubviews(of: sut.view).compactMap { $0 as? UIScrollView }.first { $0.refreshControl != nil })
        scroll.refreshControl?.sendActions(for: .valueChanged)

        XCTAssertEqual(viewModel.calls.last, "refresh")
    }

    func testOpenBlockPushesTheBlockScreen() {
        let navigation = UINavigationController(rootViewController: sut)

        viewModel.observableViewState.value = .openBlock(id: "6487389")

        let block = navigation.viewControllers.last as? BlockViewController
        XCTAssertEqual(block?.viewModel.blockID, "6487389")
    }

    func testEveryLabelUsesDogeSansAndAdjusts() {
        load()
        let cell = LatestBlockCell(style: .default, reuseIdentifier: nil)
        cell.configure(with: block)
        let refreshControlLabels = allSubviews(of: sut.view).compactMap { $0 as? UIRefreshControl }.flatMap(allSubviews(of:))
        let labels = [sut.view!, cell].flatMap { allSubviews(of: $0).compactMap { $0 as? UILabel } }
            .filter { label in !refreshControlLabels.contains { $0 === label } }

        XCTAssertFalse(labels.isEmpty)
        for label in labels {
            XCTAssertTrue(label.adjustsFontForContentSizeCategory, label.text ?? "")
            XCTAssertTrue(label.font.fontName.hasPrefix("DogeSans"), label.text ?? "")
        }
    }
}
