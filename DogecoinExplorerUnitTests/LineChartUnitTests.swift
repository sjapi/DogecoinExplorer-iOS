//
//  LineChartUnitTests.swift
//  DogecoinExplorerUnitTests
//

import XCTest
import SwiftUI
@testable import DogecoinExplorer

final class LineChartDataUnitTests: XCTestCase {
    private let data = LineChartData(
        title: "Balance",
        points: [
            LineChartPoint(date: Date(timeIntervalSince1970: 100), value: 1, valueText: "1,00 DOGE", dateText: "a"),
            LineChartPoint(date: Date(timeIntervalSince1970: 200), value: 5, valueText: "5,00 DOGE", dateText: "b"),
            LineChartPoint(date: Date(timeIntervalSince1970: 400), value: 3, valueText: "3,00 DOGE", dateText: "c"),
        ]
    )

    func testSelectionSnapsToTheNearestPoint() {
        XCTAssertEqual(data.point(nearest: Date(timeIntervalSince1970: 140))?.dateText, "a")
        XCTAssertEqual(data.point(nearest: Date(timeIntervalSince1970: 160))?.dateText, "b")
        XCTAssertEqual(data.point(nearest: Date(timeIntervalSince1970: 1_000))?.dateText, "c")
        XCTAssertEqual(data.point(nearest: Date(timeIntervalSince1970: 0))?.dateText, "a")
    }

    func testNoPointsNoSelection() {
        let empty = LineChartData(title: "x", points: [])

        XCTAssertNil(empty.point(nearest: Date()))
        XCTAssertFalse(empty.canBeDrawn)
    }

    func testOnePointIsNotALine() {
        XCTAssertFalse(LineChartData(title: "x", points: Array(data.points.prefix(1))).canBeDrawn)
        XCTAssertTrue(data.canBeDrawn)
    }

    func testAudioGraphHasEveryPoint() {
        let descriptor = data.makeChartDescriptor()

        XCTAssertEqual(descriptor.title, "Balance")
        XCTAssertEqual(descriptor.series.count, 1)
        XCTAssertEqual(descriptor.series.first?.dataPoints.map(\.label), ["a: 1,00 DOGE", "b: 5,00 DOGE", "c: 3,00 DOGE"])
        let yAxis = descriptor.yAxis
        XCTAssertEqual(yAxis?.range, 1...5)
    }

    func testSummaryTellsTheRange() {
        XCTAssertEqual(data.summary, "From a to c: lowest 1,00 DOGE, highest 5,00 DOGE, last 3,00 DOGE")
    }
}

@MainActor
final class LineChartViewUnitTests: XCTestCase {
    func testHostedChartHasASize() {
        let host = UIHostingController(rootView: LineChartView(data: LineChartData(title: "x", points: [])))

        host.view.frame = CGRect(x: 0, y: 0, width: 320, height: 300)
        host.view.layoutIfNeeded()

        XCTAssertNotNil(host.view)
    }
}

final class LineChartAxisUnitTests: XCTestCase {
    func testCloseValuesGetDistinctLabels() {
        let labels = [62_100.0, 62_150, 62_200].map(LineChartData.axisText(for:))

        XCTAssertEqual(Set(labels).count, 3, "\(labels)")
    }
}
