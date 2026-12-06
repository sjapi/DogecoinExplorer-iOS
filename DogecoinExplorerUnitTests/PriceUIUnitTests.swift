//
//  PriceUIUnitTests.swift
//  DogecoinExplorerUnitTests
//
//  The views of the price, portfolio and chart features.
//

import XCTest
@testable import DogecoinExplorer

// MARK: - Mocks
private final class MainViewModelStub: MainViewModel {
    var observableViewState: Observable<MainViewState> = .init(value: .initial)
    var trackedAddresses: [(address: String, name: String)] = [("DH5ya...3mr7L", "Mine"), ("DQL55...jb6Wa", "Other")]
    func viewWillAppear() {}
    func deleteAddress(at indexPath: IndexPath) -> Bool { true }
    func renameAddress(at indexPath: IndexPath, newName: String?) {}
    func didTapSearchButton(text: String?) {}
    func didSelectAddress(at indexPath: IndexPath) {}
}

private final class PortfolioViewModelStub: PortfolioViewModel {
    var observableViewState: Observable<PortfolioViewState> = .init(value: .hidden)
    private(set) var refreshes = 0
    var balances: [Int: String] = [:]
    func refresh() { refreshes += 1 }
    func balance(at row: Int) -> String? { balances[row] }
}

// MARK: - Helpers
@MainActor
func subviewsDeep(of view: UIView) -> [UIView] {
    view.subviews + view.subviews.flatMap { subviewsDeep(of: $0) }
}

@MainActor
func visibleTexts(in view: UIView) -> [String] {
    subviewsDeep(of: view).compactMap { $0 as? UILabel }.filter { !$0.isHidden }.compactMap(\.text)
}

@MainActor
final class PortfolioUIUnitTests: XCTestCase {
    func testPortfolioCardShowsTheTotal() {
        let view = PortfolioView()

        view.configure(.loaded(Portfolio(doge: "120,50 DOGE", usd: "12,05 USD", note: nil)))

        XCTAssertEqual(visibleTexts(in: view), ["Portfolio", "120,50 DOGE", "12,05 USD"])
        XCTAssertTrue(view.isAccessibilityElement)
        XCTAssertEqual(view.accessibilityLabel, "Portfolio: 120,50 DOGE, 12,05 USD")
    }

    func testPortfolioCardWithoutPriceHidesDollars() {
        let view = PortfolioView()

        view.configure(.loaded(Portfolio(doge: "1,00 DOGE", usd: nil, note: "Without 1 address that could not be loaded")))

        XCTAssertEqual(visibleTexts(in: view), ["Portfolio", "1,00 DOGE", "Without 1 address that could not be loaded"])
    }

    func testPortfolioCardSaysWhenNothingLoaded() {
        let view = PortfolioView()

        view.configure(.failed)

        XCTAssertTrue(visibleTexts(in: view).contains("Could not load the balances"))
    }

    func testPortfolioCardUsesDogeSansAndDynamicType() {
        for label in subviewsDeep(of: PortfolioView()).compactMap({ $0 as? UILabel }) {
            XCTAssertTrue(label.font.fontName.hasPrefix("DogeSans"))
            XCTAssertTrue(label.adjustsFontForContentSizeCategory)
            XCTAssertEqual(label.numberOfLines, 0)
        }
    }

    func testMainScreenShowsThePortfolioAboveTheList() throws {
        let portfolio = PortfolioViewModelStub()
        let viewController = MainViewController(viewModel: MainViewModelStub(), portfolioViewModel: portfolio)
        viewController.loadViewIfNeeded()

        portfolio.observableViewState.value = .loaded(Portfolio(doge: "120,50 DOGE", usd: "12,05 USD", note: nil))

        let table = try XCTUnwrap(subviewsDeep(of: viewController.view).compactMap { $0 as? UITableView }.first)
        let header = try XCTUnwrap(table.tableHeaderView)
        XCTAssertTrue(visibleTexts(in: header).contains("120,50 DOGE"))
    }

    func testMainScreenHasNoPortfolioWithoutAddresses() throws {
        let portfolio = PortfolioViewModelStub()
        let viewController = MainViewController(viewModel: MainViewModelStub(), portfolioViewModel: portfolio)
        viewController.loadViewIfNeeded()

        portfolio.observableViewState.value = .hidden

        let table = try XCTUnwrap(subviewsDeep(of: viewController.view).compactMap { $0 as? UITableView }.first)
        XCTAssertNil(table.tableHeaderView)
    }

    func testMainScreenRefreshesThePortfolioWhenShown() {
        let portfolio = PortfolioViewModelStub()
        let viewController = MainViewController(viewModel: MainViewModelStub(), portfolioViewModel: portfolio)
        viewController.loadViewIfNeeded()

        viewController.beginAppearanceTransition(true, animated: false)
        viewController.endAppearanceTransition()

        XCTAssertEqual(portfolio.refreshes, 1)
    }

    func testTrackedAddressRowShowsItsBalance() throws {
        let portfolio = PortfolioViewModelStub()
        portfolio.balances = [0: "100,50 DOGE"]
        let viewController = MainViewController(viewModel: MainViewModelStub(), portfolioViewModel: portfolio)
        viewController.loadViewIfNeeded()
        let table = try XCTUnwrap(subviewsDeep(of: viewController.view).compactMap { $0 as? UITableView }.first)

        let first = viewController.tableView(table, cellForRowAt: IndexPath(row: 0, section: 0))
        let second = viewController.tableView(table, cellForRowAt: IndexPath(row: 1, section: 0))

        XCTAssertEqual(visibleTexts(in: first.contentView), ["Mine", "DH5ya...3mr7L", "100,50 DOGE"])
        XCTAssertEqual(visibleTexts(in: second.contentView), ["Other", "DQL55...jb6Wa"])
    }
}

private final class AddressInfoViewModelStub: AddressInfoViewModel {
    var observableViewState: Observable<AddressInfoViewState> = .init(value: .initial)
    func viewDidLoad() {}
    var address: String = TestData.address
    var formattedBalance: String = "10,00 DOGE"
    var formattedBalanceUSD: String?
    var balanceHistory = BalanceHistory(balance: 0, changes: [], totalTransactions: 0, isComplete: true, now: 0)
    var totalTransactionsCount: String = "2"
    var isTracked: Bool = false
    func startTracking(name: String?) {}
    func rename(newName: String?) {}
    func deleteTracking() {}
    var numberOfLoadedTransactions: Int = 0
    func getViewModelForTransaction(at indexPath: IndexPath) -> TransactionCellViewModel {
        .init(style: .received, value: "+1,00 DOGE", date: "01.01.2024", hash: "abc...def")
    }
    func loadMoreTransactions() {}
    var allTransactionsLoaded: Bool = false
    func refresh() {}
    func didSelectTransaction(at indexPath: IndexPath) {}
}

@MainActor
final class AddressBalanceUIUnitTests: XCTestCase {
    private let history = BalanceHistory(
        balance: 10,
        changes: [.init(time: 1_700_000_200, amount: -3), .init(time: 1_700_000_100, amount: 13)],
        totalTransactions: 5, isComplete: false, now: 1_700_000_300
    )

    func testCardShowsDollarsUnderTheBalance() {
        let card = InformationCardView()
        card.balance = "10,00 DOGE"

        card.balanceUSD = "≈ 0,50 USD"

        XCTAssertTrue(visibleTexts(in: card).contains("10,00 DOGE\n≈ 0,50 USD"))
    }

    func testAddressScreenShowsDollarsWhenThePriceComes() {
        let viewModel = AddressInfoViewModelStub()
        let viewController = AddressInfoViewController(viewModel: viewModel)
        viewController.loadViewIfNeeded()

        viewModel.formattedBalanceUSD = "≈ 0,50 USD"
        viewModel.observableViewState.value = .priceLoaded

        XCTAssertTrue(visibleTexts(in: viewController.view).contains("10,00 DOGE\n≈ 0,50 USD"))
    }

    func testChartPointsComeFromTheHistory() {
        let data = BalanceChartCardView.chartData(for: history)

        XCTAssertEqual(data.points.map(\.value), [0, 13, 10, 10])
        XCTAssertEqual(data.points.map(\.valueText), ["0,00 DOGE", "13,00 DOGE", "10,00 DOGE", "10,00 DOGE"])
        XCTAssertEqual(data.points.last?.dateText, "Now")
        XCTAssertEqual(data.style, .step)
    }

    func testChartCardIsHonestAboutCoverage() {
        let card = BalanceChartCardView()

        card.configure(history: history)

        XCTAssertTrue(visibleTexts(in: card).contains(history.caption))
        XCTAssertFalse(card.isHidden)
    }

    func testChartCardIsHiddenWithoutTransactions() {
        let card = BalanceChartCardView()

        card.configure(history: BalanceHistory(balance: 0, changes: [], totalTransactions: 0, isComplete: true, now: 0))

        XCTAssertTrue(card.isHidden)
    }

    func testAddressScreenShowsTheChartUnderTheCard() throws {
        let viewModel = AddressInfoViewModelStub()
        viewModel.balanceHistory = history
        let viewController = AddressInfoViewController(viewModel: viewModel)
        viewController.loadViewIfNeeded()

        let chart = try XCTUnwrap(subviewsDeep(of: viewController.view).compactMap { $0 as? BalanceChartCardView }.first)
        XCTAssertFalse(chart.isHidden)
        XCTAssertTrue(viewController.children.contains { $0.view.isDescendant(of: chart) })
    }

    func testChartFollowsLoadedPages() throws {
        let viewModel = AddressInfoViewModelStub()
        let viewController = AddressInfoViewController(viewModel: viewModel)
        viewController.loadViewIfNeeded()
        let chart = try XCTUnwrap(subviewsDeep(of: viewController.view).compactMap { $0 as? BalanceChartCardView }.first)
        XCTAssertTrue(chart.isHidden)

        viewModel.balanceHistory = history
        viewModel.observableViewState.value = .finishLoadTransactions

        XCTAssertFalse(chart.isHidden)
    }
}
