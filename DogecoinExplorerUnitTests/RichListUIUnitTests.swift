//
//  RichListUIUnitTests.swift
//  DogecoinExplorerUnitTests
//

import XCTest
@testable import DogecoinExplorer

@MainActor
private final class RichListViewModelMock: RichListViewModel {
    var observableViewState: Observable<RichListViewState> = .init(value: .initial)
    let title = "Rich list"
    var subtitle = "The 1 000 richest addresses at block 6 487 390"
    var rows: [RichListRow] = []
    var allRowsLoaded = false
    var calls: [String] = []
    func viewDidLoad() { calls.append("viewDidLoad") }
    func loadMore() { calls.append("loadMore") }
    func didSelectRow(at index: Int) { calls.append("row \(index)") }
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
final class RichListUIUnitTests: XCTestCase {
    private var viewModel: RichListViewModelMock!
    private var sut: RichListViewController!

    private let row = RichListRow(rank: "#1", name: "DEgDVFa2...Mzs1pMke", balance: "27 164 003 668,40 DOGE", share: "17,30 %",
                                  accessibilityLabel: "Rank 1, DEgDVFa2DoW1533dxeDVdTxQFhMzs1pMke, 27 164 003 668,40 DOGE",
                                  isSelectable: true)

    override func setUp() async throws {
        try await super.setUp()
        viewModel = RichListViewModelMock()
        sut = RichListViewController(viewModel: viewModel)
        sut.loadViewIfNeeded()
    }

    private func load() {
        viewModel.rows = [row, row, row]
        viewModel.observableViewState.value = .loaded
    }

    func testAppearance() {
        XCTAssertEqual(sut.navigationItem.title, "Rich list")
        XCTAssertEqual(sut.view.backgroundColor, R.Colors.background)
        XCTAssertEqual(sut.navigationItem.backButtonDisplayMode, .minimal)
        XCTAssertEqual(viewModel.calls, ["viewDidLoad"])
    }

    func testHeaderAndLoadMoreScrollWithTheRows() {
        // a plain table keeps them floating over the rows
        XCTAssertEqual(sut.tableView.style, .grouped)
    }

    func testRowsAreListedAndOpen() throws {
        load()
        let table = sut.tableView

        XCTAssertEqual(table.numberOfRows(inSection: 0), 3)
        let cell = try XCTUnwrap(table.dataSource?.tableView(table, cellForRowAt: IndexPath(row: 0, section: 0)))
        XCTAssertEqual(Set(texts(in: cell)), ["#1", "DEgDVFa2...Mzs1pMke", "27 164 003 668,40 DOGE", "17,30 %"])
        XCTAssertTrue(cell.isAccessibilityElement)
        XCTAssertEqual(cell.accessibilityLabel, row.accessibilityLabel)
        XCTAssertTrue(cell.accessibilityTraits.contains(.button))

        table.delegate?.tableView?(table, didSelectRowAt: IndexPath(row: 2, section: 0))
        XCTAssertEqual(viewModel.calls.last, "row 2")
    }

    func testRowWithoutAddressIsNotAButton() throws {
        let cell = RichListCell(style: .default, reuseIdentifier: nil)
        cell.configure(with: RichListRow(rank: "#7", name: "Non-standard script", balance: "1,00 DOGE", share: "0,01 %",
                                         accessibilityLabel: "Rank 7", isSelectable: false))

        XCTAssertFalse(cell.accessibilityTraits.contains(.button))
    }

    func testSubtitleHeader() throws {
        load()
        let header = try XCTUnwrap(sut.tableView.delegate?.tableView?(sut.tableView, viewForHeaderInSection: 0))
        XCTAssertEqual(texts(in: header), ["The 1 000 richest addresses at block 6 487 390"])
    }

    func testLoadMoreButtonUntilEverythingIsLoaded() throws {
        load()
        let footer = try XCTUnwrap(sut.tableView.delegate?.tableView?(sut.tableView, viewForFooterInSection: 0))
        let button = try XCTUnwrap(allSubviews(of: footer).compactMap { $0 as? LoaderButton }.first)
        button.sendActions(for: .touchUpInside)
        XCTAssertEqual(viewModel.calls.last, "loadMore")

        viewModel.allRowsLoaded = true
        viewModel.observableViewState.value = .allRowsLoaded
        XCTAssertNil(sut.tableView.delegate?.tableView?(sut.tableView, viewForFooterInSection: 0))
    }

    func testFailedShowsTheMessage() throws {
        viewModel.observableViewState.value = .failed(message: "No internet connection")

        let empty = try XCTUnwrap(allSubviews(of: sut.view).compactMap { $0 as? EmptyView }.first)
        XCTAssertTrue(texts(in: empty).contains("No internet connection"))
        XCTAssertFalse(empty.isHidden)
    }

    func testPushOpensTheAddress() {
        let navigation = UINavigationController(rootViewController: sut)
        let model = AddressInfoModel(address: "D8ZEVbgf4yPs3MK8dMJJ7PpSyBKsbd66TX",
                                     summary: TestData.summary(balance: "1", total: 1), page: 1, loadedTransactions: [])

        viewModel.observableViewState.value = .push(model: model)

        XCTAssertTrue(navigation.viewControllers.last is AddressInfoViewController)
    }

    func testEveryLabelUsesDogeSansAndAdjusts() {
        let cell = RichListCell(style: .default, reuseIdentifier: nil)
        cell.configure(with: row)
        let labels = allSubviews(of: cell).compactMap { $0 as? UILabel }

        XCTAssertEqual(labels.count, 4)
        for label in labels {
            XCTAssertTrue(label.adjustsFontForContentSizeCategory, label.text ?? "")
            XCTAssertTrue(label.font.fontName.hasPrefix("DogeSans"), label.text ?? "")
        }
    }

    // MARK: - Wiring
    func testAssemblyBuildsTheRichList() throws {
        let viewController = try XCTUnwrap(Assembly.setupRichListModule() as? RichListViewController)
        XCTAssertTrue(viewController.viewModel is RichListViewModelImpl)
    }

    func testNetworkScreenOpensTheRichList() {
        let network = NetworkViewController(viewModel: NetworkViewModelImpl(networkManager: FakeNetworkManager()))
        let navigation = UINavigationController(rootViewController: network)
        network.loadViewIfNeeded()

        network.viewModel.didTapRichList()

        XCTAssertTrue(navigation.viewControllers.last is RichListViewController)
    }
}
