//
//  PriceServiceUnitTests.swift
//  DogecoinExplorerUnitTests
//

import XCTest
@testable import DogecoinExplorer

/// Test answers for the price features.
enum PriceTestData {
    static func networkStatus(price: String?) -> NetworkStatusModel {
        NetworkStatusModel(
            network: "doge", blockCount: 1, bestBlockHash: "hash", hashrate: 1,
            mempool: MempoolModel(txs: 0, bytes: 0, updatedAt: 0, blocks: []),
            priceUSD: price.map { Decimal(string: $0)! }
        )
    }
}

/// A clock the test moves by hand.
final class TestClock: @unchecked Sendable {
    private let lock = NSLock()
    private var _now = Date(timeIntervalSince1970: 1_800_000_000)

    var now: Date { lock.withLock { _now } }

    func advance(by seconds: TimeInterval) {
        lock.withLock { _now += seconds }
    }
}

/// Counts calls from any thread.
final class PriceCallCounter: @unchecked Sendable {
    private let lock = NSLock()
    private var _count = 0

    var count: Int { lock.withLock { _count } }

    func increment() {
        lock.withLock { _count += 1 }
    }
}

final class PriceServiceUnitTests: XCTestCase {
    private var network: FakeNetworkManager!
    private var clock: TestClock!
    private var calls: PriceCallCounter!
    private var sut: CachedPriceService!

    override func setUp() {
        super.setUp()
        network = FakeNetworkManager()
        clock = TestClock()
        calls = PriceCallCounter()
        network.networkStatus = { [calls] in
            calls!.increment()
            return PriceTestData.networkStatus(price: "0.0496")
        }
        sut = CachedPriceService(networkManager: network, maxAge: 60, now: { [clock] in clock!.now })
    }

    func testPriceComesFromTheNetworkStatus() async throws {
        let price = try await sut.priceUSD()

        XCTAssertEqual(price, Decimal(string: "0.0496"))
    }

    func testPriceIsCachedForAWhile() async throws {
        _ = try await sut.priceUSD()
        clock.advance(by: 59)
        _ = try await sut.priceUSD()

        XCTAssertEqual(calls.count, 1)
    }

    func testOldPriceIsLoadedAgain() async throws {
        _ = try await sut.priceUSD()
        clock.advance(by: 61)
        _ = try await sut.priceUSD()

        XCTAssertEqual(calls.count, 2)
    }

    func testScreensAskingAtOnceShareOneRequest() async throws {
        network.networkStatus = { [calls] in
            calls!.increment()
            try await Task.sleep(nanoseconds: 50_000_000)
            return PriceTestData.networkStatus(price: "0.05")
        }

        let service: CachedPriceService = sut
        async let first = service.priceUSD()
        async let second = service.priceUSD()
        async let third = service.priceUSD()
        let prices = try await [first, second, third]

        XCTAssertEqual(prices, Array(repeating: Decimal(string: "0.05"), count: 3))
        XCTAssertEqual(calls.count, 1)
    }

    func testFailureIsNotCached() async throws {
        network.networkStatus = { throw NetworkError.timeout }
        do {
            _ = try await sut.priceUSD()
            XCTFail("expected an error")
        } catch {}

        network.networkStatus = { PriceTestData.networkStatus(price: "0.07") }
        let price = try await sut.priceUSD()

        XCTAssertEqual(price, Decimal(string: "0.07"))
    }

    func testUnknownPriceIsNil() async throws {
        network.networkStatus = { PriceTestData.networkStatus(price: nil) }

        let price = try await sut.priceUSD()

        XCTAssertNil(price)
    }
}

final class FiatFormattingUnitTests: XCTestCase {
    func testDollarsUseTheAppAmountFormat() {
        XCTAssertEqual(FiatFormatter.usd(Decimal(string: "3087.125")!), "3 087,13 USD")
        XCTAssertEqual(FiatFormatter.usd(Decimal(string: "1234567")!), "1 234 567,00 USD")
    }

    func testBelowOneDollarShowsFourDecimals() {
        XCTAssertEqual(FiatFormatter.usd(Decimal(string: "0.04960333")!), "0,0496 USD")
        XCTAssertEqual(FiatFormatter.usd(Decimal(string: "0.5")!), "0,50 USD")
    }

    func testDogeAmountInDollarsIsExact() {
        // 62 235.38467666 DOGE at 0.0496 USD = 3 086.875079962336
        XCTAssertEqual(FiatFormatter.usd(doge: Decimal(string: "62235.38467666")!, price: Decimal(string: "0.0496")!),
                       "3 086,88 USD")
    }

    func testNegativeAmountKeepsItsSign() {
        XCTAssertEqual(FiatFormatter.usd(Decimal(string: "-12.5")!), "-12,50 USD")
    }
}
