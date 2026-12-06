//
//  WidgetRenderUnitTests.swift
//  DogecoinExplorerUnitTests
//
//  Renders every widget family at the normal and a large text size. With `TEST_RUNNER_WIDGET_SHOTS_DIR=<folder>`
//  passed to xcodebuild, the pictures are saved there as PNGs to look at.
//

import SwiftUI
import WidgetKit
import XCTest
@testable import DogecoinExplorer

@MainActor
final class WidgetRenderUnitTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    /// Widget sizes of a 6.3" iPhone, in points.
    private static let sizes: [WidgetFamily: CGSize] = [
        .systemSmall: CGSize(width: 170, height: 170),
        .systemMedium: CGSize(width: 364, height: 170),
        .accessoryRectangular: CGSize(width: 172, height: 76),
        .accessoryCircular: CGSize(width: 76, height: 76),
        .accessoryInline: CGSize(width: 257, height: 26),
    ]

    private static let textSizes: [(name: String, size: DynamicTypeSize)] = [("normal", .large), ("large", .xxxLarge)]

    /// Draws `view` like the system does: content margins and the black background on the Home Screen,
    /// a dark wallpaper on the Lock Screen.
    private func render(_ name: String, family: WidgetFamily, @ViewBuilder view: () -> some View,
                        file: StaticString = #filePath, line: UInt = #line) throws {
        let size = try XCTUnwrap(Self.sizes[family])
        let isAccessory = [.accessoryRectangular, .accessoryCircular, .accessoryInline].contains(family)
        for textSize in Self.textSizes {
            let content = view()
                .padding(isAccessory ? 0 : 16)
                .frame(width: size.width, height: size.height)
                .background(isAccessory ? Color(white: 0.25) : WidgetStyle.background)
                .clipShape(RoundedRectangle(cornerRadius: family == .accessoryCircular ? size.width / 2 : isAccessory ? 8 : 22))
                .padding(8)
                .background(Color(white: 0.12))
                .environment(\.dynamicTypeSize, textSize.size)
                .environment(\.colorScheme, .dark)
            let renderer = ImageRenderer(content: content)
            renderer.scale = 3
            let image = try XCTUnwrap(renderer.uiImage, "\(name) \(textSize.name)", file: file, line: line)
            XCTAssertEqual(image.size.width, size.width + 16, accuracy: 1, file: file, line: line)

            if let folder = ProcessInfo.processInfo.environment["WIDGET_SHOTS_DIR"] {
                let url = URL(fileURLWithPath: folder).appending(path: "\(name)-\(family)-\(textSize.name).png")
                try XCTUnwrap(image.pngData()).write(to: url)
            }
        }
    }

    // MARK: - Price
    func testRendersThePriceWidgetInEveryFamily() throws {
        let entries = ["price": PriceEntry.sample(at: now),
                       "price-down": PriceEntry(date: now, priceUSD: Decimal(string: "0.0489"), change24h: -0.0817,
                                                points: (0...24).map { 0.053 - Double($0) * 0.0002 }),
                       "price-unavailable": PriceEntry(date: now, priceUSD: nil, change24h: nil, points: [])]
        for (name, entry) in entries {
            for family in PriceWidgetView.families {
                try render(name, family: family) { PriceWidgetView(entry: entry, family: family) }
            }
        }
    }

    func testPriceWidgetOpensThePrice() {
        XCTAssertEqual(PriceWidgetView.link, .price)
    }

    // MARK: - Portfolio
    func testRendersThePortfolioWidgetInEveryFamily() throws {
        let entries = ["portfolio": PortfolioEntry.sample(at: now),
                       "portfolio-empty": PortfolioEntry(date: now, content: .empty),
                       "portfolio-failed": PortfolioEntry(date: now, content: .failed)]
        for (name, entry) in entries {
            for family in PortfolioWidgetView.families {
                try render(name, family: family) { PortfolioWidgetView(entry: entry, family: family) }
            }
        }
    }

    func testPortfolioWidgetOpensThePortfolio() {
        XCTAssertEqual(PortfolioWidgetView.link, .portfolio)
    }

    func testCompactTotalFitsTheCircularWidget() {
        XCTAssertEqual(PortfolioWidgetView.compact(Decimal(string: "152340.5")!), "152K")
        XCTAssertEqual(PortfolioWidgetView.compact(Decimal(string: "1234567")!), "1.23M")
        XCTAssertEqual(PortfolioWidgetView.compact(Decimal(string: "12.5")!), "12.5")
    }
}
