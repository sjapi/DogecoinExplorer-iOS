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
