//
//  AddressCopyUnitTests.swift
//  DogecoinExplorerUnitTests
//
//  The address of the address screen is copied with a button, like the hash of a transaction.
//

import XCTest
@testable import DogecoinExplorer

private final class CopyAddressViewModelStub: AddressInfoViewModel {
    var observableViewState: Observable<AddressInfoViewState> = .init(value: .initial)
    func viewDidLoad() {}
    var address: String = DogeChainFixtures.address
    var formattedBalance = "0,00 DOGE"
    var totalTransactionsCount = "0"
    var isTracked = false
    func startTracking(name: String?) {}
    func rename(newName: String?) {}
    func deleteTracking() {}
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
final class AddressCopyUnitTests: XCTestCase {
    func testAddressCardHasACopyButtonBesideTheAddress() throws {
        let card = InformationCardView()
        card.address = DogeChainFixtures.address

        let button = try XCTUnwrap(subviews(of: card).compactMap { $0 as? UIButton }.first)

        XCTAssertEqual(button.accessibilityLabel, "Copy address")
        XCTAssertEqual(button.configuration?.image, UIImage(systemName: "doc.on.doc"))
        // on the pale yellow card what is pressed is black
        XCTAssertEqual(button.configuration?.baseForegroundColor, .black)
    }

    func testTheButtonCopiesTheWholeAddressAndSaysSo() throws {
        let window = UIWindow(frame: UIScreen.main.bounds)
        let viewController = AddressInfoViewController(viewModel: CopyAddressViewModelStub())
        window.rootViewController = viewController
        window.makeKeyAndVisible()
        defer { window.isHidden = true }
        UIPasteboard.general.string = "something else"
        let button = try XCTUnwrap(subviews(of: viewController.view).compactMap { $0 as? UIButton }
            .first { $0.accessibilityLabel == "Copy address" })

        button.sendActions(for: .touchUpInside)

        XCTAssertEqual(UIPasteboard.general.string, DogeChainFixtures.address)
        let toast = try XCTUnwrap(subviews(of: window).compactMap { $0 as? ToastView }.first)
        XCTAssertEqual(subviews(of: toast).compactMap { ($0 as? UILabel)?.text }, ["The address was copied"])
    }
}
