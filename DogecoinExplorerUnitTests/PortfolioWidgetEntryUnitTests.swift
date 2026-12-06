//
//  PortfolioWidgetEntryUnitTests.swift
//  DogecoinExplorerUnitTests
//
//  What the Portfolio widget shows, built from the shared snapshot and the network.
//

import XCTest
@testable import DogecoinExplorer

final class PortfolioWidgetEntryUnitTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let third = "DQL55LjFkYagcCdx9HXztYAepcXY3jb6Wa"

    private func snapshot(_ addresses: [(String, String)]) -> WidgetSnapshot {
        WidgetSnapshot(addresses: addresses.enumerated().map { .init(address: $1.0, name: $1.1, order: $0) })
    }

    /// `balances`: nil makes that address fail.
    private func entry(_ snapshot: WidgetSnapshot?, balances: [String: String?], price: String? = "0.1") async -> PortfolioEntry {
        let network = FakeNetworkManager()
        network.networkStatus = { PriceTestData.networkStatus(price: price) }
        network.address = { address, page in
            XCTAssertEqual(page, 1)
            guard let balance = balances[address] ?? nil else { throw NetworkError.timeout }
            return PortfolioTestData.address(address, balance: balance)
        }
        return await WidgetEntryBuilder(networkManager: network).portfolioEntry(snapshot: snapshot, at: now)
    }

    private func portfolio(_ entry: PortfolioEntry, file: StaticString = #filePath, line: UInt = #line) throws -> PortfolioEntry.Portfolio {
        guard case .loaded(let portfolio) = entry.content else {
            XCTFail("not loaded: \(entry.content)", file: file, line: line)
            throw XCTSkip()
        }
        return portfolio
    }

    func testIsEmptyWithoutTrackedAddresses() async {
        let never = await entry(nil, balances: [:])
        let none = await entry(snapshot([]), balances: [:])

        XCTAssertEqual(never.content, .empty)
        XCTAssertEqual(none.content, .empty)
        XCTAssertEqual(none.date, now)
    }

    func testTotalsTheAddressesInDogeAndUSD() async throws {
        let entry = await entry(snapshot([(TestData.address, "Savings"), (TestData.other, "")]),
                                balances: [TestData.address: "100.5", TestData.other: "20"])
        let portfolio = try portfolio(entry)

        XCTAssertEqual(portfolio.totalDoge, Decimal(string: "120.5"))
        XCTAssertEqual(portfolio.totalUSD, Decimal(string: "12.05"))
        XCTAssertEqual(portfolio.dogeText, "120,50 DOGE")
        XCTAssertEqual(portfolio.usdText, "12,05 USD")
        XCTAssertEqual(portfolio.missing, 0)
    }

    func testRowsGoFromTheLargestBalanceAndKeepTheAppOrderOnATie() async throws {
        let entry = await entry(snapshot([(TestData.address, "Savings"), (TestData.other, ""), (third, "Cold")]),
                                balances: [TestData.address: "5", TestData.other: "50", third: "5"])
        let rows = try portfolio(entry).rows

        XCTAssertEqual(rows.map(\.address), [TestData.other, TestData.address, third])
        XCTAssertEqual(rows.map(\.title), ["D7Jeq...QjgiG", "Savings", "Cold"])
        XCTAssertEqual(rows.first?.balanceText, "50,00 DOGE")
        XCTAssertEqual(rows.first?.link, .address(TestData.other))
    }

    func testLeavesOutAnAddressThatDidNotLoad() async throws {
        let entry = await entry(snapshot([(TestData.address, "Savings"), (TestData.other, "")]),
                                balances: [TestData.address: "100", TestData.other: nil])
        let portfolio = try portfolio(entry)

        XCTAssertEqual(portfolio.totalDoge, 100)
        XCTAssertEqual(portfolio.rows.map(\.address), [TestData.address])
        XCTAssertEqual(portfolio.missing, 1)
    }

    func testHasNoUSDWithoutAPrice() async throws {
        let entry = await entry(snapshot([(TestData.address, "")]), balances: [TestData.address: "1"], price: nil)

        XCTAssertNil(try portfolio(entry).totalUSD)
        XCTAssertNil(try portfolio(entry).usdText)
    }

    func testFailsWhenNoBalanceLoaded() async {
        let entry = await entry(snapshot([(TestData.address, "")]), balances: [TestData.address: nil])

        XCTAssertEqual(entry.content, .failed)
    }

    func testSampleIsLoaded() throws {
        XCTAssertFalse(try portfolio(PortfolioEntry.sample(at: now)).rows.isEmpty)
    }
}
