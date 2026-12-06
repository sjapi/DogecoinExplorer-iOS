//
//  PriceWidgetEntryUnitTests.swift
//  DogecoinExplorerUnitTests
//
//  What the DOGE price widget shows, built from the network.
//

import XCTest
@testable import DogecoinExplorer

final class PriceWidgetEntryUnitTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let hour = 3_600

    /// Hourly points ending at `end`, oldest first.
    private func chart(_ values: [Double], end: Int = 1_799_996_400) -> ChartModel {
        let start = end - (values.count - 1) * hour
        return ChartModel(series: "price_usd", interval: "hour", points: values.enumerated().map {
            ChartPoint(time: start + $0.offset * hour, label: nil, value: $0.element, breakdown: nil)
        })
    }

    private func entry(price: String?, chart: ChartModel?, file: StaticString = #filePath) async -> PriceEntry {
        let network = FakeNetworkManager()
        network.networkStatus = { PriceTestData.networkStatus(price: price) }
        network.chart = { series, interval in
            XCTAssertEqual(series, .priceUSD, file: file)
            XCTAssertEqual(interval, .hour, file: file)
            guard let chart else { throw NetworkError.timeout }
            return chart
        }
        return await WidgetEntryBuilder(networkManager: network).priceEntry(at: now)
    }

    func testHasThePriceThe24HourChangeAndTheLastDayOfPoints() async {
        // 30 hours of points: the sparkline keeps the last 25 (24 hours), the change compares with 24 hours ago
        let values = (0..<30).map { 0.1 + Double($0) * 0.001 }
        let entry = await entry(price: "0.1311", chart: chart(values))

        XCTAssertEqual(entry.date, now)
        XCTAssertEqual(entry.priceUSD, Decimal(string: "0.1311"))
        XCTAssertEqual(entry.points, Array(values.suffix(25)))
        XCTAssertEqual(entry.change24h!, 0.1311 / 0.105 - 1, accuracy: 1e-9)
        XCTAssertEqual(entry.priceText, "0,1311 USD")
        XCTAssertEqual(entry.changeText, "+24,86 %")
        XCTAssertTrue(entry.isUp)
    }

    func testAFallShowsAMinusSign() async {
        let entry = await entry(price: "0.09", chart: chart(Array(repeating: 0.1, count: 25)))

        XCTAssertEqual(entry.changeText, "−10,00 %")
        XCTAssertFalse(entry.isUp)
    }

    func testUsesTheLastPointWhenTheNetworkHasNoPrice() async {
        let entry = await entry(price: nil, chart: chart([0.1, 0.11]))

        XCTAssertEqual(entry.priceUSD, Decimal(string: "0.11"))
        XCTAssertNil(entry.change24h, "two hours of points say nothing about 24 hours")
        XCTAssertNil(entry.changeText)
    }

    func testShowsThePriceWithoutAChart() async {
        let entry = await entry(price: "0.2", chart: nil)

        XCTAssertEqual(entry.priceText, "0,20 USD")
        XCTAssertEqual(entry.points, [])
        XCTAssertNil(entry.change24h)
    }

    func testHasNoPriceWhenNothingLoaded() async {
        let network = FakeNetworkManager()
        let entry = await WidgetEntryBuilder(networkManager: network).priceEntry(at: now)

        XCTAssertNil(entry.priceUSD)
        XCTAssertEqual(entry.priceText, "—")
    }

    func testSampleHasEverything() {
        let sample = PriceEntry.sample(at: now)

        XCTAssertNotNil(sample.priceUSD)
        XCTAssertNotNil(sample.change24h)
        XCTAssertEqual(sample.points.count, 25)
    }
}
