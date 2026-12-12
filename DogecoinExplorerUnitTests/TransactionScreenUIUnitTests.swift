//
//  TransactionScreenUIUnitTests.swift
//  DogecoinExplorerUnitTests
//

import XCTest
@testable import DogecoinExplorer

@MainActor
private func subviews(of view: UIView) -> [UIView] {
    view.subviews + view.subviews.flatMap { subviews(of: $0) }
}

@MainActor
final class TransactionScreenUIUnitTests: XCTestCase {
    private func makeViewController(viewedAddress: String?) throws -> TransactionInfoViewController {
        let model = try JSONDecoder().decode(TransactionResponseModel.self, from: Data(DogeChainFixtures.transaction.utf8)).data
        let viewModel = TransactionInfoViewModelImpl(model: model, viewedAddress: viewedAddress, networkManager: FakeNetworkManager())
        let viewController = TransactionInfoViewController(viewModel: viewModel)
        viewController.loadViewIfNeeded()
        return viewController
    }

    private func cell(_ viewController: TransactionInfoViewController, _ section: TransactionInfoSection, row: Int = 0) -> UITableViewCell {
        viewController.tableView(viewController.tableView, cellForRowAt: IndexPath(row: row, section: section.rawValue))
    }

    func testViewedAddressIsAButtonAndGoesBackToTheAddressScreen() throws {
        let viewController = try makeViewController(viewedAddress: DogeChainFixtures.address)
        let addressScreen = UIViewController()
        let navigation = UINavigationController(rootViewController: addressScreen)
        navigation.pushViewController(viewController, animated: false)
        let indexPath = IndexPath(row: 1, section: TransactionInfoSection.outputs.rawValue)

        let cell = viewController.tableView(viewController.tableView, cellForRowAt: indexPath)
        XCTAssertTrue(cell.accessibilityTraits.contains(.button))
        XCTAssertEqual(cell.accessibilityHint, "Goes back to the address")

        viewController.tableView(viewController.tableView, didSelectRowAt: indexPath)

        XCTAssertTrue(navigation.viewControllers.last === addressScreen)
    }

    func testDetailsAreOneCard() throws {
        let viewController = try makeViewController(viewedAddress: nil)
        XCTAssertEqual(viewController.tableView(viewController.tableView, numberOfRowsInSection: TransactionInfoSection.details.rawValue), 1)
        XCTAssertEqual(viewController.tableView(viewController.tableView, numberOfRowsInSection: TransactionInfoSection.outputs.rawValue), 2)
    }

    func testHeaderShowsDirectionAmountAndAProgressOnlyWhileConfirming() throws {
        let viewController = try makeViewController(viewedAddress: DogeChainFixtures.address)
        let header = cell(viewController, .header)
        let texts = subviews(of: header).compactMap { ($0 as? UILabel)?.text }

        XCTAssertTrue(texts.contains("Received"))
        XCTAssertTrue(texts.contains("+0,02 DOGE"))
        XCTAssertTrue(texts.contains(DogeChainFixtures.hash))
        let progress = try XCTUnwrap(subviews(of: header).compactMap { $0 as? UIProgressView }.first)
        XCTAssertTrue(progress.isHidden, "7 472 confirmations need no progress")
        let copy = try XCTUnwrap(subviews(of: header).compactMap { $0 as? UIButton }.first)
        XCTAssertEqual(copy.accessibilityLabel, "Copy hash")
    }

    func testConfirmationProgressHasATrackThatCanBeSeenOnTheCard() throws {
        let header = TransactionHeaderCell(style: .default, reuseIdentifier: nil)
        header.configure(header: TransactionHeader(title: "Received", amount: "+1,00 DOGE", tone: .received, status: .confirming(2),
                                                   statusText: "2 of 6 confirmations", hash: "abc"))
        let progress = try XCTUnwrap(subviews(of: header).compactMap { $0 as? UIProgressView }.first)

        XCTAssertFalse(progress.isHidden)
        XCTAssertEqual(progress.progress, 2.0 / 6.0, accuracy: 0.001)
        // black on the dark card was invisible
        XCTAssertEqual(progress.trackTintColor, R.Colors.lightGray.withAlphaComponent(0.35))
        XCTAssertEqual(progress.progressTintColor, .white)
    }

    func testViewedAddressEntryIsOutlinedAndTagged() throws {
        let viewController = try makeViewController(viewedAddress: DogeChainFixtures.address)
        let mine = cell(viewController, .outputs, row: 1)
        let theirs = cell(viewController, .outputs, row: 0)

        XCTAssertEqual(mine.backgroundConfiguration?.strokeColor, R.Colors.lightGray)
        XCTAssertNil(theirs.backgroundConfiguration?.strokeColor)
        XCTAssertTrue(mine.accessibilityLabel?.hasSuffix("this address") ?? false)
        XCTAssertTrue(theirs.accessibilityTraits.contains(.button))
    }

    func testLabelsAdjustToContentSize() throws {
        let viewController = try makeViewController(viewedAddress: DogeChainFixtures.address)
        for section in TransactionInfoSection.allCases {
            for label in subviews(of: cell(viewController, section)).compactMap({ $0 as? UILabel }) {
                XCTAssertTrue(label.adjustsFontForContentSizeCategory, "\(section): \(label.text ?? "")")
            }
        }
    }
}
