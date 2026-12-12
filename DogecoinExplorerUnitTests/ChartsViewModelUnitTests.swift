//
//  ChartsViewModelUnitTests.swift
//  DogecoinExplorerUnitTests
//

import XCTest
@testable import DogecoinExplorer

@MainActor
final class ChartsViewModelUnitTests: XCTestCase {
    /// 6 Dec 2026 16:00 UTC, the start of the newest hourly bucket.
    private let latest = 1_796_572_800
    private var network: FakeNetworkManager!
    private var requests: [(ChartSeries, ChartInterval)] = []
    private var clock: TestClock!
    private var sut: ChartsViewModelImpl!
    private var recorder: StateRecorder<ChartsViewState>!

    override func setUp() async throws {
        try await super.setUp()
        network = FakeNetworkManager()
        clock = TestClock()
        clock.advance(by: TimeInterval(latest + 1_800) - clock.now.timeIntervalSince1970)
        requests = []
        network.chart = { [unowned self] series, interval in
            await MainActor.run { self.requests.append((series, interval)) }
            return self.chart(series, interval)
        }
        sut = ChartsViewModelImpl(networkManager: network, now: { [clock] in clock!.now })
        recorder = StateRecorder(sut.observableViewState)
    }

    /// Hourly points over 90 days, value = index; weekly 52, monthly 156.
    private nonisolated func chart(_ series: ChartSeries, _ interval: ChartInterval) -> ChartModel {
        let latest = 1_796_572_800
        let step: Int, count: Int
        switch interval {
        case .hour: (step, count) = (3_600, 2_161)
        case .week: (step, count) = (604_800, 52)
        default: (step, count) = (2_592_000, 156)
        }
        let points = (0..<count).map { index in
            #"{"t":\#(latest - (count - 1 - index) * step),"label":"","v":\#(index + 1)}"#
        }
        let json = #"{"series":"\#(series.rawValue)","interval":"\#(interval.rawValue)","points":[\#(points.joined(separator: ","))]}"#
        return try! JSONDecoder().decode(ChartModel.self, from: Data(json.utf8))
    }

    private var loaded: LineChartData? {
        if case .loaded(let data, _) = recorder.states.last { return data }
        return nil
    }

    private var footnote: String? {
        if case .loaded(_, let footnote) = recorder.states.last { return footnote }
        return nil
    }

    private func waitForLoaded() async {
        await waitUntil {
            switch self.recorder.states.last {
            case .loaded?, .failed?, .empty?: return true
            default: return false
            }
        }
    }

    func testOpensOnThePriceOfTheLastWeek() async {
        sut.viewDidLoad()
        await waitForLoaded()

        XCTAssertEqual(sut.selectedMetric, .price)
        XCTAssertEqual(sut.selectedRange, .week)
        XCTAssertEqual(requests.map(\.0), [.priceUSD])
        XCTAssertEqual(requests.map(\.1), [.hour])
        XCTAssertEqual(loaded?.points.count, 7 * 24 + 1)
    }

    func testEveryMetricHasItsSeries() {
        XCTAssertEqual(ChartMetric.allCases.map(\.series), [.priceUSD, .hashrate, .difficulty, .txCount, .feesMedian])
        XCTAssertEqual(ChartMetric.allCases.map(\.title), ["DOGE price", "Hashrate", "Difficulty", "Transactions", "Median fee"])
    }

    func testRangesMapToIntervals() {
        XCTAssertEqual(ChartRange.allCases.map(\.title), ["1D", "1W", "1M", "1Y", "All"])
        XCTAssertEqual(ChartRange.allCases.map(\.interval), [.hour, .hour, .hour, .week, .month])
    }

    func testDayKeepsTheLast24Hours() async {
        sut.viewDidLoad()
        await waitForLoaded()

        sut.select(range: .day)
        await waitForLoaded()

        XCTAssertEqual(loaded?.points.count, 25)
        XCTAssertEqual(loaded?.points.last?.value, 2_161)
    }

    func testHourlyRangesShareOneRequest() async {
        sut.viewDidLoad()
        await waitForLoaded()
        sut.select(range: .day)
        await waitForLoaded()
        sut.select(range: .month)
        await waitForLoaded()

        XCTAssertEqual(requests.count, 1)
        XCTAssertEqual(loaded?.points.count, 30 * 24 + 1)
    }

    func testYearAndAllUseWholeSeries() async {
        sut.select(range: .year)
        await waitForLoaded()
        XCTAssertEqual(loaded?.points.count, 52)

        sut.select(range: .all)
        await waitForLoaded()
        XCTAssertEqual(loaded?.points.count, 156)
        XCTAssertEqual(requests.map(\.1), [.week, .month])
    }

    func testChangingTheMetricLoadsItsSeries() async {
        sut.viewDidLoad()
        await waitForLoaded()

        sut.select(metric: .hashrate)
        await waitForLoaded()

        XCTAssertEqual(requests.map(\.0), [.priceUSD, .hashrate])
        XCTAssertEqual(loaded?.title, "Hashrate")
    }

    func testShowsLoadingWhileItLoads() {
        sut.viewDidLoad()

        guard case .loading = recorder.states.first else { return XCTFail("\(recorder.states)") }
    }

    func testFailureSaysSoAndRetryLoadsAgain() async {
        network.chart = { _, _ in throw NetworkError.timeout }
        sut.viewDidLoad()
        await waitForLoaded()
        guard case .failed(let text) = recorder.states.last else { return XCTFail("\(recorder.states)") }
        XCTAssertEqual(text, NetworkError.timeout.description)

        network.chart = { [unowned self] series, interval in self.chart(series, interval) }
        sut.retry()
        await waitForLoaded()

        XCTAssertNotNil(loaded)
    }

    func testOnlyTheLastChoiceIsShown() async {
        network.chart = { [unowned self] series, interval in
            if series == .priceUSD { try await Task.sleep(nanoseconds: 100_000_000) }
            return self.chart(series, interval)
        }

        sut.viewDidLoad()
        sut.select(metric: .difficulty)
        await waitForLoaded()
        try? await Task.sleep(nanoseconds: 150_000_000)

        XCTAssertEqual(loaded?.title, "Difficulty")
    }

    func testValuesAreFormattedForTheMetric() {
        XCTAssertEqual(ChartMetric.price.format(0.0489912), "0,049 USD")
        XCTAssertEqual(ChartMetric.hashrate.format(3_347_255_608_797_348.5), "3,35 PH/s")
        XCTAssertEqual(ChartMetric.hashrate.format(950), "950,00 H/s")
        XCTAssertEqual(ChartMetric.difficulty.format(27_478_920.06), "27 478 920")
        XCTAssertEqual(ChartMetric.transactions.format(203_353), "203 353")
        XCTAssertEqual(ChartMetric.medianFee.format(0.41281985), "0,4128 DOGE")
    }

    func testDatesFitTheInterval() {
        // 6 Dec 2026 16:00 UTC
        let utc = TimeZone(identifier: "UTC")!
        XCTAssertEqual(ChartRange.day.dateText(for: latest, timeZone: utc), "6 Dec 2026, 16:00")
        XCTAssertEqual(ChartRange.year.dateText(for: latest, timeZone: utc), "Week of 6 Dec 2026")
        XCTAssertEqual(ChartRange.all.dateText(for: latest, timeZone: utc), "Dec 2026")
    }

    func testUnfinishedHourIsLeftOutOfCounts() async {
        // the newest hour started 30 minutes ago: its count is partial
        sut.select(metric: .transactions)
        await waitForLoaded()

        XCTAssertEqual(loaded?.points.last?.value, 2_160)
    }

    func testFootnoteTellsTheBuckets() async {
        sut.viewDidLoad()
        await waitForLoaded()
        XCTAssertEqual(footnote, "Hourly values over the last week")

        sut.select(range: .all)
        await waitForLoaded()
        XCTAssertEqual(footnote, "Monthly values since 2014")  // 155 fake 30-day months back
    }

    func testMissingValuesAreSkipped() async {
        network.chart = { _, _ in
            let json = #"{"series":"price_usd","interval":"month","points":[{"t":1,"v":null},{"t":2,"v":0.1},{"t":3,"v":0.2}]}"#
            return try! JSONDecoder().decode(ChartModel.self, from: Data(json.utf8))
        }

        sut.select(range: .all)
        await waitForLoaded()

        XCTAssertEqual(loaded?.points.map(\.value), [0.1, 0.2])
    }

    func testNoPointsIsEmpty() async {
        network.chart = { _, _ in
            try! JSONDecoder().decode(ChartModel.self, from: Data(#"{"series":"x","interval":"month","points":[]}"#.utf8))
        }

        sut.select(range: .all)
        await waitForLoaded()

        guard case .empty = recorder.states.last else { return XCTFail("\(recorder.states)") }
    }
}
