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
    var numberOfSections: Int = 0
    func getNumberOfItems(in section: Int) -> Int { 0 }
    func getTitle(for section: Int) -> String? { nil }
    func configureDetailCell(at indexPath: IndexPath) -> (title: String, value: String) { ("", "") }
    func configureInputCell(at indexPath: IndexPath) -> (from: String, amount: String) { ("", "") }
    func configureOutputCell(at indexPath: IndexPath) -> (to: String, amount: String) { ("", "") }
    func didTapCell(at indexPath: IndexPath) {}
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
}
