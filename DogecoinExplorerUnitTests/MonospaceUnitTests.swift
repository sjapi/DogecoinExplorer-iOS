//
//  MonospaceUnitTests.swift
//  DogecoinExplorerUnitTests
//
//  Hashes and addresses are monospaced: 0/O and 1/l look alike in DogeSans.
//

import XCTest
@testable import DogecoinExplorer

@MainActor
private func labels(in view: UIView) -> [UILabel] {
    view.subviews.compactMap { $0 as? UILabel } + view.subviews.flatMap { labels(in: $0) }
}

private func isMonospaced(_ font: UIFont?) -> Bool {
    font?.fontDescriptor.symbolicTraits.contains(.traitMonoSpace) ?? false
}

@MainActor
final class MonospaceUnitTests: XCTestCase {
    private let txid = DogeChainFixtures.hash
    private let address = DogeChainFixtures.address

    // MARK: - Font
    func testMonospacedFontFollowsDynamicType() {
        let large = UITraitCollection(preferredContentSizeCategory: .large)
        let huge = UITraitCollection(preferredContentSizeCategory: .accessibilityExtraLarge)
        for style in [UIFont.TextStyle.headline, .body, .footnote] {
            let font = UIFont.monospaced(style: style)
            XCTAssertTrue(isMonospaced(font))
            let scaled = UIFontMetrics(forTextStyle: style)
            XCTAssertGreaterThan(scaled.scaledValue(for: 10, compatibleWith: huge), scaled.scaledValue(for: 10, compatibleWith: large))
        }
        // not wider than the text font of the same style
        XCTAssertLessThan(UIFont.monospaced(style: .body).pointSize, UIFont.dogeSans(style: .body).pointSize)
    }

    func testDogeSansDigitsAreAlreadyTabular() {
        // the font has no "tnum" feature and needs none: every digit is as wide as the others
        let font = UIFont.dogeSans(style: .headline)
        let widths = Set("0123456789".map { (String($0) as NSString).size(withAttributes: [.font: font]).width })
        XCTAssertEqual(widths.count, 1)
    }

    // MARK: - Balanced lines
    func testAWholeValueIsCutIntoLinesOfTheSameLength() {
        XCTAssertEqual(txid.balancedLines(maxLength: 64), [txid])
        XCTAssertEqual(txid.balancedLines(maxLength: 61).map(\.count), [32, 32], "not 61 and an orphan of 3")
        XCTAssertEqual(txid.balancedLines(maxLength: 30).map(\.count), [22, 21, 21])
        XCTAssertEqual(address.balancedLines(maxLength: 31).map(\.count), [17, 17])
        XCTAssertEqual(txid.balancedLines(maxLength: 30).joined(), txid)
        XCTAssertEqual(txid.balancedLines(maxLength: 0), [txid])
        XCTAssertEqual("".balancedLines(maxLength: 5), [""])
    }

    func testWholeValueLabelGrowsByBalancedLines() {
        let label = WholeValueLabel(style: .footnote)
        label.text = txid
        let character = ("0" as NSString).size(withAttributes: [.font: label.font!]).width
        // room for 40 characters: two lines of 32
        let width = character * 40 + 1

        let size = label.systemLayoutSizeFitting(CGSize(width: width, height: 0), withHorizontalFittingPriority: .required,
                                                 verticalFittingPriority: .fittingSizeLevel)

        XCTAssertEqual(label.lines(forWidth: width).map(\.count), [32, 32])
        XCTAssertEqual(size.height, ceil(label.font.lineHeight * 2), accuracy: 1)
        XCTAssertEqual(label.text, txid, "the whole value stays the text: for VoiceOver and for copying")
        XCTAssertTrue(isMonospaced(label.font))
        XCTAssertTrue(label.adjustsFontForContentSizeCategory)
    }

    // MARK: - Where
    func testShortHashesAndAddressesInRowsAreMonospaced() throws {
        let tracked = TrackedAddressCell(style: .default, reuseIdentifier: nil)
        tracked.configure(address: "DH5yai…R3mr7L", name: "Savings")
        XCTAssertTrue(isMonospaced(labels(in: tracked).first { $0.text == "DH5yai…R3mr7L" }?.font))
        XCTAssertFalse(isMonospaced(labels(in: tracked).first { $0.text == "Savings" }?.font))

        let transaction = TransactionCell(style: .default, reuseIdentifier: nil)
        transaction.configure(viewModel: .init(style: .received, value: "+1,00 DOGE", date: "1 Jan 2026", hash: "ca469638…9c2a2bbd"))
        XCTAssertTrue(isMonospaced(labels(in: transaction).first { $0.text == "ca469638…9c2a2bbd" }?.font))

        let blockTransaction = BlockTransactionCell(style: .default, reuseIdentifier: nil)
        blockTransaction.configure(with: BlockTransactionRow(title: "ca469638…9c2a2bbd", subtitle: "Coinbase", accessibilityLabel: ""))
        XCTAssertTrue(isMonospaced(labels(in: blockTransaction).first { $0.text == "ca469638…9c2a2bbd" }?.font))
        XCTAssertFalse(isMonospaced(labels(in: blockTransaction).first { $0.text == "Coinbase" }?.font))

        let entry = TransactionEntryCell(style: .default, reuseIdentifier: nil)
        entry.configure(entry: .init(address: address, addressText: "DH5yai…R3mr7L", amount: "1", isViewedAddress: false, canOpen: true,
                                     accessibilityLabel: ""))
        XCTAssertTrue(isMonospaced(labels(in: entry).first { $0.text == "DH5yai…R3mr7L" }?.font))
        entry.configure(entry: .init(address: nil, addressText: "No address", amount: "1", isViewedAddress: false, canOpen: false,
                                     accessibilityLabel: ""))
        XCTAssertFalse(isMonospaced(labels(in: entry).first { $0.text == "No address" }?.font))
    }

    func testANameIsNotMonospacedAndAnAddressInItsPlaceIs() {
        let rich = RichListCell(style: .default, reuseIdentifier: nil)
        rich.configure(with: RichListRow(rank: "#1", name: "DH5yai…R3mr7L", balance: "1", share: "1 %", accessibilityLabel: "",
                                         isSelectable: true, nameIsAddress: true))
        XCTAssertTrue(isMonospaced(labels(in: rich).first { $0.text == "DH5yai…R3mr7L" }?.font))
        rich.configure(with: RichListRow(rank: "#1", name: "Robinhood", balance: "1", share: "1 %", accessibilityLabel: "", isSelectable: true))
        XCTAssertFalse(isMonospaced(labels(in: rich).first { $0.text == "Robinhood" }?.font))

        let block = LatestBlockCell(style: .default, reuseIdentifier: nil)
        block.configure(with: LatestBlockRow(height: "1", age: "now", details: "1 txs", miner: "DH5yai…R3mr7L", accessibilityLabel: "",
                                             minerIsAddress: true))
        XCTAssertTrue(isMonospaced(labels(in: block).first { $0.text == "DH5yai…R3mr7L" }?.font))
        block.configure(with: LatestBlockRow(height: "1", age: "now", details: "1 txs", miner: "ViaBTC", accessibilityLabel: ""))
        XCTAssertFalse(isMonospaced(labels(in: block).first { $0.text == "ViaBTC" }?.font))

        let card = NetworkCardView()
        card.configure(with: NetworkCard(title: "Details", style: .plain, rows: [
            .init(title: "Hash", value: "ca469638…9c2a2bbd", isMonospaced: true), .init(title: "Size", value: "1 B"),
        ]))
        XCTAssertTrue(isMonospaced(labels(in: card).first { $0.text == "ca469638…9c2a2bbd" }?.font))
        XCTAssertFalse(isMonospaced(labels(in: card).first { $0.text == "1 B" }?.font))
    }

    func testTheSubjectOfAScreenIsWholeAndMonospaced() throws {
        let header = TransactionHeaderCell(style: .default, reuseIdentifier: nil)
        header.configure(header: TransactionHeader(title: "Received", amount: "+1,00 DOGE", tone: .received, status: .pending,
                                                   statusText: "", hash: txid))
        XCTAssertTrue(labels(in: header).first { $0.text == txid } is WholeValueLabel)

        let card = InformationCardView()
        card.address = address
        XCTAssertTrue(labels(in: card).first { $0.text == address } is WholeValueLabel)

        let qr = Assembly.setupAddressQRModule(address: address)
        qr.loadViewIfNeeded()
        XCTAssertTrue(labels(in: qr.view).first { $0.text == address } is WholeValueLabel)
    }
}
