//
//  AddressFilterUIUnitTests.swift
//  DogecoinExplorerUnitTests
//

import XCTest
@testable import DogecoinExplorer

@MainActor
private final class FilterAddressViewModelMock: AddressInfoViewModel {
    var observableViewState: Observable<AddressInfoViewState> = .init(value: .initial)
    func viewDidLoad() {}
    var address = TestData.address
    var formattedBalance = "1,00 DOGE"
    var totalTransactionsCount = "1"
    var isTracked = false
    func startTracking(name: String?) {}
    func rename(newName: String?) {}
    func deleteTracking() {}
    var numberOfLoadedTransactions = 1
    func getViewModelForTransaction(at indexPath: IndexPath) -> TransactionCellViewModel {
        .init(style: .received, value: "+1,00 DOGE", date: "1 Jan 2026", hash: "abc…def", badge: "Pending")
    }
    func loadMoreTransactions() {}
    var allTransactionsLoaded = false
    func refresh() {}
    func didSelectTransaction(at indexPath: IndexPath) {}
    var selectedFilter: TransactionFilter = .all
    var picked: [TransactionFilter] = []
    func selectFilter(_ filter: TransactionFilter) { picked.append(filter) }
    var transactionsTitle = "No sent transactions loaded"
}

@MainActor
private func filterTestSubviews(of view: UIView) -> [UIView] {
    view.subviews + view.subviews.flatMap { filterTestSubviews(of: $0) }
}

@MainActor
final class AddressFilterUIUnitTests: XCTestCase {
    func testFilterControlPicksTheFilter() throws {
        let viewModel = FilterAddressViewModelMock()
        let viewController = AddressInfoViewController(viewModel: viewModel)
        viewController.loadViewIfNeeded()
        let control = try XCTUnwrap(filterTestSubviews(of: viewController.view).compactMap { $0 as? TransactionFilterControl }.first)

        XCTAssertEqual((0..<control.numberOfSegments).map { control.titleForSegment(at: $0) }, ["All", "Received", "Sent", "Pending"])
        control.selectedSegmentIndex = TransactionFilter.sent.rawValue
        control.sendActions(for: .valueChanged)

        XCTAssertEqual(viewModel.picked, [.sent])
    }

    func testListTitleComesFromTheViewModel() throws {
        let viewController = AddressInfoViewController(viewModel: FilterAddressViewModelMock())
        viewController.loadViewIfNeeded()
        let header = try XCTUnwrap(viewController.tableView(UITableView(), viewForHeaderInSection: 0))
        XCTAssertEqual(filterTestSubviews(of: header).compactMap { ($0 as? UILabel)?.text }.first, "No sent transactions loaded")
    }

    func testPendingRowShowsAndReadsItsBadge() throws {
        let cell = TransactionCell(style: .default, reuseIdentifier: nil)
        cell.configure(viewModel: .init(style: .sent, value: "-5,00 DOGE", date: "1 Jan 2026", hash: "abc…def", badge: "Pending"))
        let badge = try XCTUnwrap(filterTestSubviews(of: cell).compactMap { $0 as? BadgeLabel }.first)

        XCTAssertFalse(badge.superview?.isHidden ?? true)
        XCTAssertEqual(badge.text, "Pending")
        XCTAssertEqual(cell.accessibilityLabel, "Sent, Pending, -5,00 DOGE, 1 Jan 2026, abc…def")

        cell.configure(viewModel: .init(style: .sent, value: "-5,00 DOGE", date: "1 Jan 2026", hash: "abc…def"))
        XCTAssertTrue(badge.superview?.isHidden ?? false)
    }

    // MARK: - A long amount with large text
    private func laidOutCell(value: String, width: CGFloat) -> (TransactionCell, state: UILabel, amount: UILabel) {
        let cell = TransactionCell(style: .default, reuseIdentifier: nil)
        cell.configure(viewModel: .init(style: .received, value: value, date: "20 Oct 2026", hash: "1b51a116…37f5eee8"))
        let size = cell.systemLayoutSizeFitting(CGSize(width: width, height: 0), withHorizontalFittingPriority: .required,
                                                verticalFittingPriority: .fittingSizeLevel)
        cell.frame = CGRect(origin: .zero, size: size)
        cell.layoutIfNeeded()
        let labels = filterTestSubviews(of: cell).compactMap { $0 as? UILabel }
        return (cell, labels.first { $0.text == "Received" }!, labels.first { $0.text == value }!)
    }

    func testAmountGoesUnderTheDirectionInsteadOfCuttingIt() {
        let (cell, state, amount) = laidOutCell(value: "+0,95347802 DOGE", width: 330)

        XCTAssertGreaterThanOrEqual(state.frame.width, state.intrinsicContentSize.width - 0.5, "“Received” is not cut to “Rece…”")
        XCTAssertGreaterThanOrEqual(amount.frame.width, amount.intrinsicContentSize.width - 0.5)
        let stateFrame = state.convert(state.bounds, to: cell)
        let amountFrame = amount.convert(amount.bounds, to: cell)
        XCTAssertGreaterThanOrEqual(amountFrame.minY, stateFrame.maxY)
        XCTAssertEqual(amount.textAlignment, .left)
    }

    func testAmountStaysBesideTheDirectionWhenBothFit() {
        let (cell, state, amount) = laidOutCell(value: "+1,00 DOGE", width: 390)

        let stateFrame = state.convert(state.bounds, to: cell)
        let amountFrame = amount.convert(amount.bounds, to: cell)
        XCTAssertEqual(stateFrame.midY, amountFrame.midY, accuracy: 2)
        XCTAssertGreaterThan(amountFrame.minX, stateFrame.maxX)
        XCTAssertEqual(amount.textAlignment, .right)
    }
}
