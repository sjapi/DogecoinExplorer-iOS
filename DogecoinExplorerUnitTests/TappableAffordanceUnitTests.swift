//
//  TappableAffordanceUnitTests.swift
//  DogecoinExplorerUnitTests
//
//  The rule: a row that opens a screen shows the shared chevron, and nothing else does.
//

import XCTest
@testable import DogecoinExplorer

@MainActor
private func subviews(of view: UIView) -> [UIView] {
    view.subviews + view.subviews.flatMap { subviews(of: $0) }
}

@MainActor
private func visibleChevrons(in view: UIView) -> [DisclosureChevronView] {
    subviews(of: view).compactMap { $0 as? DisclosureChevronView }.filter { !$0.isHidden }
}

@MainActor
final class TappableAffordanceUnitTests: XCTestCase {
    func testTheChevronIsOneSymbolOneSizeOneColour() {
        let chevron = DisclosureChevronView()
        XCTAssertEqual(chevron.image, UIImage(systemName: "chevron.right"))
        XCTAssertEqual(chevron.tintColor, R.Colors.lightGray)
        XCTAssertEqual(chevron.preferredSymbolConfiguration, UIImage.SymbolConfiguration(textStyle: .footnote, scale: .medium))
        XCTAssertFalse(chevron.isAccessibilityElement)

        // on the pale yellow hero card the same chevron is dark: light gray cannot be seen there
        let onAccent = DisclosureChevronView(onAccent: true)
        XCTAssertEqual(onAccent.image, chevron.image)
        XCTAssertEqual(onAccent.preferredSymbolConfiguration, chevron.preferredSymbolConfiguration)
        XCTAssertEqual(onAccent.tintColor, UIColor.black.withAlphaComponent(0.5))
    }

    func testRowsThatOpenAScreenShowTheChevron() {
        let tracked = TrackedAddressCell(style: .default, reuseIdentifier: nil)
        tracked.configure(address: "DH5yai…R3mr7L", name: "Savings")

        let transaction = TransactionCell(style: .default, reuseIdentifier: nil)
        transaction.configure(viewModel: .init(style: .received, value: "+1,00 DOGE", date: "1 Jan 2026", hash: "abc…def"))

        let block = LatestBlockCell(style: .default, reuseIdentifier: nil)
        block.configure(with: LatestBlockRow(height: "1", age: "now", details: "1 txs", miner: nil, accessibilityLabel: ""))

        let rich = RichListCell(style: .default, reuseIdentifier: nil)
        rich.configure(with: RichListRow(rank: "#1", name: "Pool", balance: "1", share: "1 %", accessibilityLabel: "", isSelectable: true))

        let blockTransaction = BlockTransactionCell(style: .default, reuseIdentifier: nil)
        blockTransaction.configure(with: BlockTransactionRow(title: "abc", subtitle: nil, accessibilityLabel: ""))

        let entry = TransactionEntryCell(style: .default, reuseIdentifier: nil)
        entry.configure(entry: .init(address: "D1", addressText: "D1", amount: "1", isViewedAddress: false, canOpen: true, accessibilityLabel: ""))

        let details = TransactionDetailsCell(style: .default, reuseIdentifier: nil)
        details.configure(rows: [.init(kind: .block, title: "Block", value: "1", isLink: true)])

        let entryRow = DisclosureRowControl(title: "Charts")

        for view in [tracked, transaction, block, rich, blockTransaction, entry, details, entryRow] as [UIView] {
            XCTAssertEqual(visibleChevrons(in: view).count, 1, "\(type(of: view))")
        }
    }

    func testRowsThatOpenNothingHaveNoChevron() {
        let rich = RichListCell(style: .default, reuseIdentifier: nil)
        rich.configure(with: RichListRow(rank: "#1", name: "Non-standard script", balance: "1", share: "1 %",
                                         accessibilityLabel: "", isSelectable: false))

        let entry = TransactionEntryCell(style: .default, reuseIdentifier: nil)
        entry.configure(entry: .init(address: nil, addressText: "No address", amount: "1", isViewedAddress: false,
                                     canOpen: false, accessibilityLabel: ""))

        let details = TransactionDetailsCell(style: .default, reuseIdentifier: nil)
        details.configure(rows: [.init(kind: .fee, title: "Fee", value: "1", isLink: false)])

        let header = TransactionHeaderCell(style: .default, reuseIdentifier: nil)

        for view in [rich, entry, details, header] as [UIView] {
            XCTAssertTrue(visibleChevrons(in: view).isEmpty, "\(type(of: view))")
        }
    }
}
