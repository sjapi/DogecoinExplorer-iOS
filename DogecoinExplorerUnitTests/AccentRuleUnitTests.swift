//
//  AccentRuleUnitTests.swift
//  DogecoinExplorerUnitTests
//
//  The rule: accent is the hero card, what can be pressed and the tab bar. Text that only informs is neutral.
//

import XCTest
@testable import DogecoinExplorer

@MainActor
private func subviews(of view: UIView) -> [UIView] {
    view.subviews + view.subviews.flatMap { subviews(of: $0) }
}

@MainActor
final class AccentRuleUnitTests: XCTestCase {
    private func assertNoAccent(in view: UIView, file: StaticString = #filePath, line: UInt = #line) {
        for subview in [view] + subviews(of: view) {
            if let label = subview as? UILabel {
                XCTAssertNotEqual(label.textColor, R.Colors.accent, "\(type(of: view)): \(label.text ?? "")", file: file, line: line)
            }
            if let image = subview as? UIImageView {
                XCTAssertNotEqual(image.tintColor, R.Colors.accent, "\(type(of: view)): image", file: file, line: line)
            }
            if let progress = subview as? UIProgressView {
                XCTAssertNotEqual(progress.progressTintColor, R.Colors.accent, "\(type(of: view)): progress", file: file, line: line)
            }
            XCTAssertNotEqual(subview.backgroundColor, R.Colors.accent, "\(type(of: view)): \(type(of: subview))", file: file, line: line)
        }
    }

    func testAmountsAreWhiteWhicheverWayTheyWent() {
        XCTAssertEqual(R.Colors.received, .white)
        XCTAssertEqual(R.Colors.sent, .white)
    }

    func testRowsThatOnlyInformHaveNoAccent() {
        let tracked = TrackedAddressCell(style: .default, reuseIdentifier: nil)
        tracked.configure(address: "DH5yai…R3mr7L", name: "Savings", balance: "1,00 DOGE")

        let received = TransactionCell(style: .default, reuseIdentifier: nil)
        received.configure(viewModel: .init(style: .received, value: "+1,00 DOGE", date: "1 Jan 2026", hash: "abc…def", badge: "Pending"))

        let block = LatestBlockCell(style: .default, reuseIdentifier: nil)
        block.configure(with: LatestBlockRow(height: "1", age: "now", details: "1 txs", miner: "ViaBTC", accessibilityLabel: ""))

        let rich = RichListCell(style: .default, reuseIdentifier: nil)
        rich.configure(with: RichListRow(rank: "#1", name: "Pool", balance: "1", share: "1 %", accessibilityLabel: "", isSelectable: true))

        let coinbase = BlockTransactionCell(style: .default, reuseIdentifier: nil)
        coinbase.configure(with: BlockTransactionRow(title: "abc", subtitle: "Coinbase", accessibilityLabel: ""))

        let card = NetworkCardView()
        card.configure(with: NetworkCard(title: "Mempool", style: .plain, rows: [.init(title: "Size", value: "1 B")]))

        let details = TransactionDetailsCell(style: .default, reuseIdentifier: nil)
        details.configure(rows: [.init(kind: .block, title: "Block", value: "1", isLink: true)])

        for view in [tracked, received, block, rich, coinbase, card, details, EmptyView(), BalanceChartCardView()] as [UIView] {
            assertNoAccent(in: view)
        }
    }

    func testTransactionHeaderHasNoAccentInAnyStatus() {
        for status in [ConfirmationStatus.pending, .confirming(3), .confirmed(7)] {
            let header = TransactionHeaderCell(style: .default, reuseIdentifier: nil)
            header.configure(header: TransactionHeader(title: "Received", amount: "+1,00 DOGE", tone: .received, status: status,
                                                       statusText: "", hash: "abc"))
            let labels = subviews(of: header).compactMap { $0 as? UILabel }
            XCTAssertEqual(labels.first { $0.text == "+1,00 DOGE" }?.textColor, .white)
            for label in labels {
                XCTAssertNotEqual(label.textColor, R.Colors.accent, label.text ?? "")
                XCTAssertNotEqual(label.backgroundColor, R.Colors.accent, label.text ?? "")
            }
            let progress = subviews(of: header).compactMap { $0 as? UIProgressView }.first
            XCTAssertEqual(progress?.progressTintColor, .white)
        }
    }

    func testAddressesOfATransactionAreWhiteAndNotUnderlined() throws {
        for isViewed in [false, true] {
            let entry = TransactionEntryCell(style: .default, reuseIdentifier: nil)
            entry.configure(entry: .init(address: "D1", addressText: "D1", amount: "1", isViewedAddress: isViewed, canOpen: true,
                                         accessibilityLabel: ""))
            assertNoAccent(in: entry)
            let address = try XCTUnwrap(subviews(of: entry).compactMap { $0 as? UILabel }.first { $0.text == "D1" })
            XCTAssertEqual(address.textColor, .white)
            XCTAssertNil(address.attributedText?.attribute(.underlineStyle, at: 0, effectiveRange: nil))
            XCTAssertEqual(entry.backgroundConfiguration?.strokeColor, isViewed ? R.Colors.lightGray : nil)
        }
    }

    func testBadgesAreNeutral() {
        let badge = BadgeLabel()
        badge.configure(text: "Confirmed", style: .outlined)
        XCTAssertEqual(badge.backgroundColor, .clear)
        XCTAssertEqual(badge.textColor, R.Colors.lightGray)
        XCTAssertEqual(badge.layer.borderWidth, 1)

        badge.configure(text: "Pending", style: .filled)
        XCTAssertEqual(badge.backgroundColor, .white)
        XCTAssertEqual(badge.textColor, .black)
        XCTAssertEqual(badge.layer.borderWidth, 0)
    }

    func testAmountRowShowsItsDirectionWithAnArrowAndASign() throws {
        for (style, symbol) in [(TransactionCellViewModel.TransactionStyle.received, "arrow.down.left"), (.sent, "arrow.up.right")] {
            let cell = TransactionCell(style: .default, reuseIdentifier: nil)
            cell.configure(viewModel: .init(style: style, value: "1,00 DOGE", date: "", hash: ""))
            let images = subviews(of: cell).compactMap { ($0 as? UIImageView)?.image }
            XCTAssertTrue(images.contains(try XCTUnwrap(UIImage(systemName: symbol))), symbol)
        }
    }

    func testChartKeepsTheAccentForItsLineOnly() {
        XCTAssertEqual(LineChartView.lineColor, R.Colors.accent)
        // the value read off the line is a number like any other
        XCTAssertEqual(LineChartView.valueColor, .white)
    }

    func testSheetsHaveNeutralHeadingsAndFrames() {
        let qr = Assembly.setupAddressQRModule(address: DogeChainFixtures.address)
        qr.loadViewIfNeeded()
        for label in subviews(of: qr.view).compactMap({ $0 as? UILabel }) where !(label.superview is UIButton) {
            XCTAssertNotEqual(label.textColor, R.Colors.accent, label.text ?? "")
        }
    }
}
