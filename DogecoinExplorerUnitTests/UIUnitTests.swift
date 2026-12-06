//
//  UIUnitTests.swift
//  DogecoinExplorerUnitTests
//

import XCTest
@testable import DogecoinExplorer

// MARK: - Mocks
private final class MainViewModelMock: MainViewModel {
    var observableViewState: Observable<MainViewState> = .init(value: .initial)
    var trackedAddresses: [(address: String, name: String)] = []
    func viewWillAppear() {}
    func deleteAddress(at indexPath: IndexPath) -> Bool { true }
    func renameAddress(at indexPath: IndexPath, newName: String?) {}
    func didTapSearchButton(text: String?) {}
    func didSelectAddress(at indexPath: IndexPath) {}
    func openAddress(_ address: String) {}
}

private final class AddressInfoViewModelMock: AddressInfoViewModel {
    var observableViewState: Observable<AddressInfoViewState> = .init(value: .initial)
    func viewDidLoad() {}
    var address: String = "D5RpQhaVkpHHT4n8HrPahoVWbwmSohNpEt"
    var formattedBalance: String = "0,00 DOGE"
    var totalTransactionsCount: String = "0"
    var isTracked: Bool = false
    func startTracking(name: String?) {}
    func rename(newName: String?) {}
    func deleteTracking() {}
    var numberOfLoadedTransactions: Int = 0
    func getViewModelForTransaction(at indexPath: IndexPath) -> TransactionCellViewModel {
        return .init(style: .received, value: "+1,00 DOGE", date: "01.01.2024", hash: "abc...def")
    }
    func loadMoreTransactions() {}
    var allTransactionsLoaded: Bool = false
    func refresh() {}
    func didSelectTransaction(at indexPath: IndexPath) {}
}

private final class TransactionInfoViewModelMock: TransactionInfoViewModel {
    var observableViewState: Observable<TransactionInfoState> = .init(value: .initial)
    var header = TransactionHeader(title: "Received", amount: "+1,00 DOGE", tone: .received, status: .pending,
                                   statusText: "Waiting for a block", hash: "abc")
    var numberOfSections: Int = 0
    func numberOfRows(in section: Int) -> Int { 0 }
    func title(for section: Int) -> String? { nil }
    func detailRow(at row: Int) -> TransactionDetailRow { .init(kind: .fee, title: "", value: "", isLink: false) }
    func entryRow(at indexPath: IndexPath) -> TransactionEntryRow {
        .init(address: nil, addressText: "", amount: "", isViewedAddress: false, canOpen: false, accessibilityLabel: "")
    }
    func didTapCell(at indexPath: IndexPath) {}
    func didTapCopyHash() {}
    func copyAddress(at indexPath: IndexPath) {}
    func openAddress(at indexPath: IndexPath) {}
    func didTapSupportView() {}
}

// MARK: - Helpers
@MainActor
private func allSubviews(of view: UIView) -> [UIView] {
    return view.subviews + view.subviews.flatMap { allSubviews(of: $0) }
}

@MainActor
private func labels(in view: UIView) -> [UILabel] {
    return allSubviews(of: view).compactMap { $0 as? UILabel }
}

private func isDogeSans(_ font: UIFont?) -> Bool {
    return font?.fontName.hasPrefix("DogeSans") ?? false
}

@MainActor
final class UIUnitTests: XCTestCase {
    // MARK: 1. Text field alert retain cycle
    func testTextFieldAlertIsReleased() {
        let presenter = UIViewController()
        weak var weakAlert: UIAlertController?
        autoreleasepool {
            let alert = presenter.makeTextFieldAlert(title: "Title") { _ in }
            weakAlert = alert
            XCTAssertNotNil(weakAlert)
        }
        XCTAssertNil(weakAlert, "UIAlertController is retained by its own Confirm action")
    }

    // MARK: 2. Cells add their content to contentView
    func testTransactionDetailCellUsesContentView() {
        let cell = TransactionDetailCell(style: .default, reuseIdentifier: nil)
        XCTAssertTrue(cell.contentView.subviews.contains { $0 is UIStackView })
        XCTAssertFalse(cell.subviews.contains { $0 is UIStackView })
    }

    func testTransactionInOutputCellUsesContentView() {
        let cell = TransactionInOutputCell(style: .default, reuseIdentifier: nil)
        XCTAssertTrue(cell.contentView.subviews.contains { $0 is UIStackView })
        XCTAssertFalse(cell.subviews.contains { $0 is UIStackView })
    }

    // MARK: 3. Toasts
    func testToastIsAttachedToWindowNotToScrollingTableView() {
        let window = UIWindow(frame: UIScreen.main.bounds)
        let viewController = TransactionInfoViewController(viewModel: TransactionInfoViewModelMock())
        window.addSubview(viewController.view)

        viewController.showToast(text: "Copied")

        XCTAssertEqual(window.subviews.filter { $0 is ToastView }.count, 1)
        XCTAssertFalse(viewController.view.subviews.contains { $0 is ToastView })
    }

    func testOnlyOneToastIsVisibleAtATime() {
        let window = UIWindow(frame: UIScreen.main.bounds)
        let viewController = UIViewController()
        window.addSubview(viewController.view)

        viewController.showToast(text: "First")
        viewController.showToast(text: "Second")

        let toasts = allSubviews(of: window).compactMap { $0 as? ToastView }
        XCTAssertEqual(toasts.count, 1)
        XCTAssertEqual(toasts.first.map { labels(in: $0).first?.text }, "Second")
    }

    func testToastSitsAboveTheTabBar() throws {
        let window = UIWindow(frame: UIScreen.main.bounds)
        let screen = UIViewController()
        let tabBarController = MainTabBarController(tabs: [.init(title: "Addresses", systemImage: "list.bullet.rectangle",
                                                                 rootViewController: screen)])
        window.rootViewController = tabBarController
        window.makeKeyAndVisible()
        defer { window.isHidden = true }
        window.layoutIfNeeded()
        XCTAssertNotNil(screen.view.window)

        screen.showToast(text: "Block not found")
        window.layoutIfNeeded()

        let toast = try XCTUnwrap(window.subviews.compactMap { $0 as? ToastView }.first)
        let tabBar = tabBarController.tabBar.convert(tabBarController.tabBar.bounds, to: window)
        XCTAssertLessThanOrEqual(toast.convert(toast.bounds, to: window).maxY, tabBar.minY)
    }

    func testToastPostsVoiceOverAnnouncement() {
        let originalAnnouncer = ToastView.announce
        defer { ToastView.announce = originalAnnouncer }
        var announced: [String] = []
        ToastView.announce = { announced.append($0) }

        UIViewController().showToast(text: "Hello")

        XCTAssertEqual(announced, ["Hello"])
    }

    // MARK: 4. Loader race
    func testLoaderStartedAgainIsNotRemovedByPreviousStop() {
        let container = UIView(frame: CGRect(x: 0, y: 0, width: 300, height: 300))
        let loader = LoaderView()

        loader.startLoading(on: container)
        loader.stopLoading()
        loader.startLoading(on: container)

        let expectation = expectation(description: "stop animation finished")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { expectation.fulfill() }
        wait(for: [expectation], timeout: 2)

        XCTAssertTrue(loader.superview === container)
    }

    func testLoaderIsRemovedAfterStop() {
        let container = UIView(frame: CGRect(x: 0, y: 0, width: 300, height: 300))
        let loader = LoaderView()

        loader.startLoading(on: container)
        loader.stopLoading()

        let expectation = expectation(description: "stop animation finished")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { expectation.fulfill() }
        wait(for: [expectation], timeout: 2)

        XCTAssertNil(loader.superview)
    }

    // MARK: 5. Search bar
    func testSearchBarTextInputTraits() throws {
        let viewController = MainViewController(viewModel: MainViewModelMock())
        viewController.loadViewIfNeeded()
        let searchBar = try XCTUnwrap(allSubviews(of: viewController.view).compactMap { $0 as? UISearchBar }.first)
        let tableView = try XCTUnwrap(viewController.view.subviews.compactMap { $0 as? UITableView }.first)

        XCTAssertEqual(searchBar.searchTextField.autocorrectionType, .no)
        XCTAssertEqual(searchBar.searchTextField.autocapitalizationType, UITextAutocapitalizationType.none)
        XCTAssertEqual(searchBar.searchTextField.spellCheckingType, .no)
        XCTAssertEqual(tableView.keyboardDismissMode, .onDrag)
    }

    // MARK: Empty list
    func testEmptyListShownAgainDoesNotStackConstraints() {
        let viewModel = MainViewModelMock()
        let viewController = MainViewController(viewModel: viewModel)
        viewController.loadViewIfNeeded()
        
        viewModel.observableViewState.value = .emptyList
        let constraintsAfterFirst = viewController.view.constraints.count
        viewModel.observableViewState.value = .emptyList
        viewModel.observableViewState.value = .emptyList
        
        XCTAssertEqual(viewController.view.constraints.count, constraintsAfterFirst)
        XCTAssertEqual(viewController.view.subviews.filter { $0 is EmptyView }.count, 1)
    }

    // MARK: 6. Back button display mode
    func testMainBackButtonDisplayModeIsMinimal() {
        let viewController = MainViewController(viewModel: MainViewModelMock())
        _ = UINavigationController(rootViewController: viewController)
        viewController.loadViewIfNeeded()
        XCTAssertEqual(viewController.navigationItem.backButtonDisplayMode, .minimal)
    }

    func testAddressInfoBackButtonDisplayModeIsMinimal() {
        let viewController = AddressInfoViewController(viewModel: AddressInfoViewModelMock())
        _ = UINavigationController(rootViewController: viewController)
        viewController.loadViewIfNeeded()
        XCTAssertEqual(viewController.navigationItem.backButtonDisplayMode, .minimal)
    }

    // MARK: 7. TransactionInfo table view style
    func testTransactionInfoTableViewIsGroupedFromInit() {
        let viewController = TransactionInfoViewController(viewModel: TransactionInfoViewModelMock())
        // loadView() alone (without viewDidLoad) creates the table view with the init style
        viewController.loadView()
        XCTAssertEqual(viewController.tableView.style, .grouped)
    }

    // MARK: 9. Accessibility
    func testSwipeActionsHaveAccessibleNames() throws {
        let viewController = MainViewController(viewModel: MainViewModelMock())
        let configuration = try XCTUnwrap(
            viewController.tableView(UITableView(), trailingSwipeActionsConfigurationForRowAt: IndexPath(row: 0, section: 0))
        )
        let names = configuration.actions.map { $0.accessibilityLabel }
        XCTAssertEqual(names, ["Delete", "Rename"])
        XCTAssertEqual(configuration.actions.map { $0.image?.accessibilityLabel }, ["Delete", "Rename"])
    }

    func testSupportViewLabelIsAccessibleLink() throws {
        let supportView = SupportView()
        let label = try XCTUnwrap(labels(in: supportView).first)
        XCTAssertTrue(label.accessibilityTraits.contains(.link))
        XCTAssertFalse((label.accessibilityLabel ?? "").isEmpty)
        XCTAssertTrue(label.adjustsFontForContentSizeCategory)
    }

    func testTransactionCellIsSingleAccessibilityElement() {
        let cell = TransactionCell(style: .default, reuseIdentifier: nil)
        cell.configure(viewModel: .init(style: .sent, value: "-5,00 DOGE", date: "01.01.2024", hash: "abc...def"))
        XCTAssertTrue(cell.isAccessibilityElement)
        XCTAssertEqual(cell.accessibilityLabel, "Sent, -5,00 DOGE, 01.01.2024, abc...def")
    }

    func testDogeSansLabelsAdjustToContentSizeCategory() {
        let views: [UIView] = [
            TransactionCell(style: .default, reuseIdentifier: nil),
            TrackedAddressCell(style: .default, reuseIdentifier: nil),
            TransactionDetailCell(style: .default, reuseIdentifier: nil),
            TransactionInOutputCell(style: .default, reuseIdentifier: nil),
            TitleView(title: "Title", height: 20),
            ToastView(),
            EmptyView(),
            InformationCardView(),
            SupportView()
        ]
        for view in views {
            for label in labels(in: view) {
                XCTAssertTrue(label.adjustsFontForContentSizeCategory, "\(type(of: view)) has a non-adjusting label")
            }
        }
    }

    func testTitleViewHeightIsMinimumNotFixed() throws {
        let titleView = TitleView(title: "Title", height: 20)
        let heightConstraint = try XCTUnwrap(titleView.constraints.first { $0.firstAttribute == .height && $0.firstItem === titleView })
        XCTAssertEqual(heightConstraint.relation, .greaterThanOrEqual)
        XCTAssertEqual(heightConstraint.constant, 20)
    }

    // MARK: 10. Buttons use configuration for title and font
    func testLoaderButtonConfigurationTitleAndFont() throws {
        let button = LoaderButton()
        let configuration = try XCTUnwrap(button.configuration)
        XCTAssertEqual(configuration.title, "Load more")
        let transformer = try XCTUnwrap(configuration.titleTextAttributesTransformer)
        XCTAssertTrue(isDogeSans(transformer.transform(AttributeContainer()).uiKit.font))
    }

    func testTrackingStateButtonConfigurationTitleAndFont() throws {
        let button = TrackingStateButton()
        XCTAssertEqual(button.configuration?.title, "Add tracking")
        XCTAssertNotNil(button.configuration?.image)
        let transformer = try XCTUnwrap(button.configuration?.titleTextAttributesTransformer)
        XCTAssertTrue(isDogeSans(transformer.transform(AttributeContainer()).uiKit.font))

        button.isTracked = true
        XCTAssertEqual(button.configuration?.title, "Delete tracking")
        XCTAssertNotNil(button.configuration?.image)
        let trackedTransformer = try XCTUnwrap(button.configuration?.titleTextAttributesTransformer)
        XCTAssertTrue(isDogeSans(trackedTransformer.transform(AttributeContainer()).uiKit.font))
    }

    // MARK: 11. Empty state
    func testAddressInfoShowsEmptyMessageWithoutTransactions() throws {
        let viewModel = AddressInfoViewModelMock()
        viewModel.numberOfLoadedTransactions = 0
        let viewController = AddressInfoViewController(viewModel: viewModel)
        viewController.loadViewIfNeeded()

        let header = try XCTUnwrap(viewController.tableView(UITableView(), viewForHeaderInSection: 0))
        XCTAssertEqual(labels(in: header).first?.text, "No transactions yet")
    }

    func testAddressInfoShowsTransactionsHeaderWithTransactions() throws {
        let viewModel = AddressInfoViewModelMock()
        viewModel.numberOfLoadedTransactions = 3
        let viewController = AddressInfoViewController(viewModel: viewModel)
        viewController.loadViewIfNeeded()

        let header = try XCTUnwrap(viewController.tableView(UITableView(), viewForHeaderInSection: 0))
        XCTAssertEqual(labels(in: header).first?.text, "Transactions")
    }
}

@MainActor
final class TransactionInfoViewModelUnitTests: XCTestCase {
    func testSupportLinkPointsToTheCurrentRepository() {
        XCTAssertEqual(TransactionInfoViewModelImpl.supportURL.absoluteString, "https://github.com/sjapi/DogecoinExplorer-iOS")
    }
}
