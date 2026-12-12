//
//  SectionTitleUnitTests.swift
//  DogecoinExplorerUnitTests
//
//  One style for the title of a section, above a list or inside a card.
//

import XCTest
@testable import DogecoinExplorer

@MainActor
private func labels(in view: UIView) -> [UILabel] {
    view.subviews.compactMap { $0 as? UILabel } + view.subviews.flatMap { labels(in: $0) }
}

@MainActor
final class SectionTitleUnitTests: XCTestCase {
    private func assertIsSectionTitle(_ label: UILabel?, file: StaticString = #filePath, line: UInt = #line) {
        guard let label else { return XCTFail("no title", file: file, line: line) }
        XCTAssertEqual(label.font, UIFont.dogeSans(style: .headline), file: file, line: line)
        XCTAssertEqual(label.textColor, .white, file: file, line: line)
        XCTAssertNotEqual(label.textAlignment, .center, file: file, line: line)
        XCTAssertTrue(label.adjustsFontForContentSizeCategory, file: file, line: line)
        XCTAssertTrue(label.accessibilityTraits.contains(.header), file: file, line: line)
    }

    func testTitleAboveAList() {
        assertIsSectionTitle(labels(in: TitleView(title: "Transactions", height: 20)).first)
    }

    func testCaptionAboveAListIsSmallAndGray() throws {
        let label = try XCTUnwrap(labels(in: TitleView(title: "The 100 richest addresses", height: 20, style: .caption)).first)
        XCTAssertEqual(label.font, UIFont.dogeSans(style: .footnote))
        XCTAssertEqual(label.textColor, R.Colors.lightGray)
        XCTAssertNotEqual(label.textAlignment, .center)
    }

    func testTitleInsideADarkCard() {
        let card = NetworkCardView()
        card.configure(with: NetworkCard(title: "Mempool", style: .plain, rows: [.init(title: "Size", value: "1 B")]))
        assertIsSectionTitle(labels(in: card).first { $0.text == "Mempool" })

        assertIsSectionTitle(labels(in: BalanceChartCardView()).first { $0.text == "Balance history" })
    }

    func testTitleInsideTheHeroCardDiffersOnlyByColor() throws {
        let card = NetworkCardView()
        card.configure(with: NetworkCard(title: "Network", style: .highlighted, rows: []))
        let label = try XCTUnwrap(labels(in: card).first { $0.text == "Network" })
        XCTAssertEqual(label.font, UIFont.dogeSans(style: .headline))
        XCTAssertEqual(label.textColor, .black)
    }

    func testTransactionScreenSectionsUseTheSharedTitle() throws {
        let model = try JSONDecoder().decode(TransactionResponseModel.self, from: Data(DogeChainFixtures.transaction.utf8)).data
        let viewModel = TransactionInfoViewModelImpl(model: model, viewedAddress: nil, networkManager: FakeNetworkManager())
        let viewController = TransactionInfoViewController(viewModel: viewModel)
        viewController.loadViewIfNeeded()

        let header = viewController.tableView(viewController.tableView, viewForHeaderInSection: TransactionInfoSection.inputs.rawValue)

        XCTAssertTrue(header is TitleView)
        assertIsSectionTitle(header.flatMap { labels(in: $0).first })
    }
}
