//
//  TrackingControlUnitTests.swift
//  DogecoinExplorerUnitTests
//
//  "Track address" / "Stop tracking": a small pill under the address card, and a question before an address is dropped.
//

import XCTest
@testable import DogecoinExplorer

private final class TrackingViewModelSpy: AddressInfoViewModel {
    var observableViewState: Observable<AddressInfoViewState> = .init(value: .initial)
    var address: String = DogeChainFixtures.address
    var formattedBalance = "0,00 DOGE"
    var totalTransactionsCount = "0"
    var trackedName: String?
    var isTracked: Bool { trackedName != nil }
    var deleteCalls = 0
    func viewDidLoad() {
        observableViewState.value = trackedName.map { .becomeTracked(name: $0) } ?? .becomeUntracked
    }
    func startTracking(name: String?) {}
    func rename(newName: String?) {}
    func deleteTracking() { deleteCalls += 1 }
    var numberOfLoadedTransactions = 0
    func getViewModelForTransaction(at indexPath: IndexPath) -> TransactionCellViewModel {
        .init(style: .received, value: "", date: "", hash: "")
    }
    func loadMoreTransactions() {}
    var allTransactionsLoaded = true
    func refresh() {}
    func didSelectTransaction(at indexPath: IndexPath) {}
}

@MainActor
private func subviews(of view: UIView) -> [UIView] {
    view.subviews + view.subviews.flatMap { subviews(of: $0) }
}

@MainActor
final class TrackingControlUnitTests: XCTestCase {
    private var window: UIWindow!

    override func tearDown() async throws {
        window?.isHidden = true
        window = nil
        try await super.tearDown()
    }

    private func makeScreen(trackedName: String?) -> (AddressInfoViewController, TrackingViewModelSpy, TrackingStateButton) {
        let viewModel = TrackingViewModelSpy()
        viewModel.trackedName = trackedName
        let viewController = AddressInfoViewController(viewModel: viewModel)
        window = UIWindow(frame: UIScreen.main.bounds)
        window.rootViewController = UINavigationController(rootViewController: viewController)
        window.makeKeyAndVisible()
        viewController.view.layoutIfNeeded()
        let button = subviews(of: viewController.view).compactMap { $0 as? TrackingStateButton }.first!
        return (viewController, viewModel, button)
    }

    // MARK: - The button
    func testTitlesSayWhatATapDoes() {
        let button = TrackingStateButton()
        XCTAssertEqual(button.configuration?.title, "Track address")
        XCTAssertEqual(button.configuration?.baseBackgroundColor, R.Colors.accent, "a primary button")

        button.isTracked = true
        XCTAssertEqual(button.configuration?.title, "Stop tracking")
        XCTAssertNotEqual(button.configuration?.baseBackgroundColor, R.Colors.accent)
    }

    func testItIsACompactPillNotACard() {
        let (viewController, _, button) = makeScreen(trackedName: "Savings")

        XCTAssertEqual(button.configuration?.cornerStyle, .capsule)
        XCTAssertLessThan(button.frame.width, viewController.view.bounds.width / 2 + 40)
        XCTAssertLessThanOrEqual(button.frame.height, 50)
        XCTAssertGreaterThanOrEqual(button.frame.height, 44, "still easy to hit")
    }

    func testItStandsRightUnderTheAddressCard() throws {
        let (viewController, _, button) = makeScreen(trackedName: nil)
        let card = try XCTUnwrap(subviews(of: viewController.view).compactMap { $0 as? InformationCardView }.first)

        let cardFrame = card.convert(card.bounds, to: viewController.view)
        let buttonFrame = button.convert(button.bounds, to: viewController.view)

        XCTAssertEqual(buttonFrame.minY, cardFrame.maxY + R.Spacing.small, accuracy: 1)
    }

    // MARK: - Stopping
    func testStoppingAsksFirst() throws {
        let (viewController, viewModel, button) = makeScreen(trackedName: "Savings")

        button.sendActions(for: .touchUpInside)

        XCTAssertEqual(viewModel.deleteCalls, 0, "one tap must not drop the address and its name")
        let alert = try XCTUnwrap(viewController.presentedViewController as? UIAlertController)
        XCTAssertEqual(alert.preferredStyle, .alert)
        XCTAssertEqual(alert.title, "Stop tracking?")
        XCTAssertEqual(alert.message, "“Savings” (DH5yai…R3mr7L) and its name will be removed from your tracked addresses.")
        XCTAssertEqual(alert.actions.map(\.title), ["Cancel", "Stop tracking"])
        XCTAssertEqual(alert.actions.map(\.style), [.cancel, .destructive])
    }

    func testConfirmingStops() {
        let (viewController, viewModel, _) = makeScreen(trackedName: "Savings")

        viewController.stopTracking()

        XCTAssertEqual(viewModel.deleteCalls, 1)
    }
}
