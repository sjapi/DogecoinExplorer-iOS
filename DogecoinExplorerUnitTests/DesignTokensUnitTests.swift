//
//  DesignTokensUnitTests.swift
//  DogecoinExplorerUnitTests
//

import XCTest
@testable import DogecoinExplorer

@MainActor
final class DesignTokensUnitTests: XCTestCase {
    func testTokens() {
        XCTAssertEqual(R.Colors.received, R.Colors.accent)
        XCTAssertEqual(R.Colors.sent, .white)
        XCTAssertEqual(R.Layout.cornerRadius, 20)
        XCTAssertEqual(R.Spacing.small, 10)
        XCTAssertEqual(R.Spacing.medium, 20)
    }

    func testTransactionCellColorsAmountsByDirection() throws {
        for (style, color) in [(TransactionCellViewModel.TransactionStyle.received, R.Colors.received), (.sent, R.Colors.sent)] {
            let cell = TransactionCell(style: .default, reuseIdentifier: nil)
            cell.configure(viewModel: .init(style: style, value: "1,00 DOGE", date: "", hash: ""))
            let amount = try XCTUnwrap(cell.contentView.allLabels.first { $0.text == "1,00 DOGE" })
            XCTAssertEqual(amount.textColor, color)
        }
    }

    func testCardsUseTheSharedCornerRadius() {
        XCTAssertEqual(InformationCardView().layer.cornerRadius, R.Layout.cornerRadius)
        XCTAssertEqual(TransactionCell(style: .default, reuseIdentifier: nil).backgroundConfiguration?.cornerRadius, R.Layout.cornerRadius)
    }
}

private extension UIView {
    var allLabels: [UILabel] {
        subviews.compactMap { $0 as? UILabel } + subviews.flatMap(\.allLabels)
    }
}
