//
//  BlockUIUnitTests.swift
//  DogecoinExplorerUnitTests
//

import XCTest
@testable import DogecoinExplorer

@MainActor
private final class BlockViewModelMock: BlockViewModel {
    var observableViewState: Observable<BlockViewState> = .init(value: .initial)
    let blockID = "6000000"
    var title = "Block 6000000"
    var cards: [NetworkCard] = []
    var transactionsTitle = "Transactions (3)"
    var transactions: [BlockTransactionRow] = []
    var hasMoreTransactions = false
    var hasPreviousBlock = true
    var hasNextBlock = false
    var calls: [String] = []
    func viewDidLoad() { calls.append("viewDidLoad") }
    func retry() { calls.append("retry") }
    func loadMoreTransactions() { calls.append("loadMore") }
    func didSelectTransaction(at index: Int) { calls.append("tx \(index)") }
    func didTapPreviousBlock() { calls.append("previous") }
    func didTapNextBlock() { calls.append("next") }
}

@MainActor
private func allSubviews(of view: UIView) -> [UIView] {
    view.subviews + view.subviews.flatMap { allSubviews(of: $0) }
}

@MainActor
private func texts(in view: UIView) -> [String] {
    allSubviews(of: view).compactMap { ($0 as? UILabel)?.text }
}

/// Shown unless it or a view it sits in is hidden.
@MainActor
private func isShown(_ view: UIView) -> Bool {
    sequence(first: view, next: \.superview).allSatisfy { !$0.isHidden }
}

@MainActor
final class BlockUIUnitTests: XCTestCase {
    private var viewModel: BlockViewModelMock!
    private var sut: BlockViewController!

    private let row = BlockTransactionRow(title: "ca46963830d638857a50acfaee60191d5ee4dddfd655265d81ee80369c2a2bbd",
                                          subtitle: "Coinbase", accessibilityLabel: "Transaction 1, Coinbase, ca4696...2a2bbd")

    override func setUp() async throws {
        try await super.setUp()
        viewModel = BlockViewModelMock()
        sut = BlockViewController(viewModel: viewModel)
        sut.loadViewIfNeeded()
    }

    private func load() {
        viewModel.title = "Block 6 000 000"
        viewModel.cards = [NetworkCard(title: "Block", style: .highlighted, rows: [.init(title: "Height", value: "6 000 000")])]
        viewModel.transactions = [row, row, row]
        viewModel.observableViewState.value = .loaded
    }

    private var transactionsSection: Int { sut.tableView.numberOfSections - 1 }

    func testAppearance() {
        XCTAssertEqual(sut.view.backgroundColor, R.Colors.background)
        XCTAssertEqual(sut.navigationItem.backButtonDisplayMode, .minimal)
        XCTAssertEqual(sut.tableView.style, .grouped)
        // a card row that stacks its value under its title at large text sizes makes its cell taller
        XCTAssertEqual(sut.tableView.selfSizingInvalidation, .enabledIncludingConstraints)
        XCTAssertEqual(viewModel.calls, ["viewDidLoad"])
    }

    func testLoadedShowsTheTitleCardsAndTransactions() throws {
        load()
        let table = sut.tableView

        XCTAssertEqual(sut.navigationItem.title, "Block 6 000 000")
        let card = try XCTUnwrap(table.dataSource?.tableView(table, cellForRowAt: IndexPath(row: 0, section: 0)))
        XCTAssertTrue(texts(in: card).contains("6 000 000"))
        XCTAssertEqual(table.numberOfRows(inSection: transactionsSection), 3)
        let header = try XCTUnwrap(table.delegate?.tableView?(table, viewForHeaderInSection: transactionsSection))
        XCTAssertEqual(texts(in: header), ["Transactions (3)"])

        let cell = try XCTUnwrap(table.dataSource?.tableView(table, cellForRowAt: IndexPath(row: 0, section: transactionsSection)))
        XCTAssertEqual(Set(texts(in: cell)), [row.title, "Coinbase"])
        XCTAssertTrue(cell.isAccessibilityElement)
        XCTAssertEqual(cell.accessibilityLabel, row.accessibilityLabel)
        XCTAssertTrue(cell.accessibilityTraits.contains(.button))

        table.delegate?.tableView?(table, didSelectRowAt: IndexPath(row: 2, section: transactionsSection))
        XCTAssertEqual(viewModel.calls.last, "tx 2")
    }

    func testLoadMoreButtonWhileThereAreMoreTransactions() throws {
        viewModel.hasMoreTransactions = true
        load()
        let table = sut.tableView
        let footer = try XCTUnwrap(table.delegate?.tableView?(table, viewForFooterInSection: transactionsSection))
        let button = try XCTUnwrap(allSubviews(of: footer).compactMap { $0 as? LoaderButton }.first)
        button.sendActions(for: .touchUpInside)
        XCTAssertEqual(viewModel.calls.last, "loadMore")

        viewModel.hasMoreTransactions = false
        viewModel.observableViewState.value = .transactionsAppended
        XCTAssertNil(table.delegate?.tableView?(table, viewForFooterInSection: transactionsSection))
    }

    func testNeighbourButtonsOpenOnlyTheBlocksThatExist() throws {
        load()
        let table = sut.tableView
        let cell = try XCTUnwrap(table.dataSource?.tableView(table, cellForRowAt: IndexPath(row: 0, section: 1)))
        let buttons = allSubviews(of: cell).compactMap { $0 as? UIButton }
            .filter { $0.accessibilityLabel == "Previous block" || $0.accessibilityLabel == "Next block" }
        let previous = try XCTUnwrap(buttons.first { $0.accessibilityLabel == "Previous block" })
        let next = try XCTUnwrap(buttons.first { $0.accessibilityLabel == "Next block" })

        XCTAssertTrue(previous.isEnabled)
        XCTAssertFalse(next.isEnabled)
        previous.sendActions(for: .touchUpInside)
        XCTAssertEqual(viewModel.calls.last, "previous")
    }

    func testFailedShowsTheMessageAndTryAgain() throws {
        viewModel.observableViewState.value = .failed(message: "Block not found")

        let empty = try XCTUnwrap(allSubviews(of: sut.view).compactMap { $0 as? EmptyView }.first)
        XCTAssertTrue(texts(in: empty).contains("Block not found"))
        XCTAssertTrue(isShown(empty))
        XCTAssertTrue(sut.tableView.isHidden)
        let retry = try XCTUnwrap(allSubviews(of: sut.view).compactMap { $0 as? LoaderButton }
            .first { $0.configuration?.title == "Try again" })
        retry.sendActions(for: .touchUpInside)
        XCTAssertEqual(viewModel.calls.last, "retry")

        load()
        XCTAssertFalse(isShown(empty))
        XCTAssertFalse(sut.tableView.isHidden)
    }

    func testOpensTransactionsAndBlocks() {
        let navigation = UINavigationController(rootViewController: sut)

        viewModel.observableViewState.value = .openTransaction(model: TestData.transaction("t1"))
        XCTAssertTrue(navigation.viewControllers.last is TransactionInfoViewController)

        viewModel.observableViewState.value = .openBlock(id: "previoushash")
        XCTAssertEqual((navigation.viewControllers.last as? BlockViewController)?.viewModel.blockID, "previoushash")
    }

    func testEveryLabelOfARowAdjustsAndOnlyTheHashIsNotDogeSans() {
        let cell = BlockTransactionCell(style: .default, reuseIdentifier: nil)
        cell.configure(with: row)
        let labels = allSubviews(of: cell).compactMap { $0 as? UILabel }

        XCTAssertEqual(labels.count, 2)
        for label in labels {
            XCTAssertTrue(label.adjustsFontForContentSizeCategory, label.text ?? "")
            // the id is monospaced, "Coinbase" is text
            XCTAssertEqual(label.font.fontName.hasPrefix("DogeSans"), label.text == "Coinbase", label.text ?? "")
        }
    }

    // MARK: - Wiring
    func testBlockFoundBySearchOpensWithoutLoading() throws {
        let viewController = try XCTUnwrap(Assembly.setupBlockModule(block: TestData.block(height: 42)) as? BlockViewController)
        viewController.loadViewIfNeeded()

        XCTAssertEqual(viewController.navigationItem.title, "Block 42")
    }

    func testMainScreenOpensTheBlockAndTheTransactionItFound() {
        let viewModel = MainViewModelImpl(networkManager: FakeNetworkManager(), storageManager: FakeStorageManager([]))
        let main = MainViewController(viewModel: viewModel)
        let navigation = UINavigationController(rootViewController: main)
        main.loadViewIfNeeded()

        viewModel.observableViewState.value = .pushBlock(model: TestData.block(height: 42))
        XCTAssertEqual((navigation.viewControllers.last as? BlockViewController)?.viewModel.title, "Block 42")

        viewModel.observableViewState.value = .pushTransaction(model: TestData.transaction("t1"))
        XCTAssertTrue(navigation.viewControllers.last is TransactionInfoViewController)
    }
}
