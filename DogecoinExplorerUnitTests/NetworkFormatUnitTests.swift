//
//  NetworkFormatUnitTests.swift
//  DogecoinExplorerUnitTests
//
//  Numbers of the Network tab and the rich list, in the app's format: spaces between thousands, a decimal comma.
//

import XCTest
@testable import DogecoinExplorer

final class NetworkFormatUnitTests: XCTestCase {
    func testWholeNumbersAreGrouped() {
        XCTAssertEqual(NetworkFormat.integer(0), "0")
        XCTAssertEqual(NetworkFormat.integer(999), "999")
        XCTAssertEqual(NetworkFormat.integer(6_487_390), "6 487 390")
        XCTAssertEqual(NetworkFormat.integer(Decimal(string: "57785783.90287036")!), "57 785 784")
    }

    func testHashrateTakesTheLargestFittingUnit() {
        XCTAssertEqual(NetworkFormat.hashrate(Decimal(string: "2188768899405747")!), "2,19 PH/s")
        XCTAssertEqual(NetworkFormat.hashrate(Decimal(string: "999")!), "999,00 H/s")
        XCTAssertEqual(NetworkFormat.hashrate(Decimal(string: "1000")!), "1,00 kH/s")
        XCTAssertEqual(NetworkFormat.hashrate(Decimal(string: "1500000000000")!), "1,50 TH/s")
        XCTAssertEqual(NetworkFormat.hashrate(Decimal(string: "3200000000000000000")!), "3,20 EH/s")
        // past the largest unit the number grows instead
        XCTAssertEqual(NetworkFormat.hashrate(Decimal(string: "4500000000000000000000")!), "4 500,00 EH/s")
        XCTAssertEqual(NetworkFormat.hashrate(0), "0,00 H/s")
    }

    func testBytesUseDecimalUnits() {
        XCTAssertEqual(NetworkFormat.bytes(0), "0 B")
        XCTAssertEqual(NetworkFormat.bytes(999), "999 B")
        XCTAssertEqual(NetworkFormat.bytes(1_000), "1,0 kB")
        XCTAssertEqual(NetworkFormat.bytes(44_215), "44,2 kB")
        XCTAssertEqual(NetworkFormat.bytes(1_250_000), "1,3 MB")
        XCTAssertEqual(NetworkFormat.bytes(3_000_000_000), "3,0 GB")
    }

    func testPercentOfAFraction() {
        XCTAssertEqual(NetworkFormat.percent(0.0334907384330217), "3,35 %")
        XCTAssertEqual(NetworkFormat.percent(0.17296800928816586), "17,30 %")
        XCTAssertEqual(NetworkFormat.percent(1), "100,00 %")
        XCTAssertEqual(NetworkFormat.percent(0), "0,00 %")
        // a tiny share is not "0,00 %"
        XCTAssertEqual(NetworkFormat.percent(0.0000123), "0,0012 %")
    }

    func testFeeRateIsInDogePerKilobyte() {
        // 1 DOGE = 100 000 000 koinu; 1 000 koinu a byte is 0,01 DOGE a kB
        XCTAssertEqual(NetworkFormat.feeRate(koinuPerByte: 1_000), "0,01 DOGE/kB")
        XCTAssertEqual(NetworkFormat.feeRate(koinuPerByte: 31_343), "0,3134 DOGE/kB")
        XCTAssertEqual(NetworkFormat.feeRate(koinuPerByte: 405_334), "4,0533 DOGE/kB")
        XCTAssertEqual(NetworkFormat.feeRate(koinuPerByte: 0), "0,00 DOGE/kB")
    }

    func testUSDPrice() {
        XCTAssertEqual(NetworkFormat.usd(Decimal(string: "0.04896067")!), "$0,0490")
        XCTAssertEqual(NetworkFormat.usd(Decimal(string: "1.5")!), "$1,50")
        XCTAssertEqual(NetworkFormat.usd(Decimal(string: "1234.567")!), "$1 234,57")
    }

    func testAgeIsRelativeToNow() {
        let now = Date(timeIntervalSince1970: 1_796_570_500)
        XCTAssertEqual(NetworkFormat.age(of: 1_796_570_500, now: now), "just now")
        XCTAssertEqual(NetworkFormat.age(of: 1_796_570_600, now: now), "just now", "a clock behind the block is not negative")
        XCTAssertEqual(NetworkFormat.age(of: 1_796_570_418, now: now), "1 min ago")
        XCTAssertEqual(NetworkFormat.age(of: 1_796_570_455, now: now), "45 s ago")
        XCTAssertEqual(NetworkFormat.age(of: 1_796_570_500 - 7_200, now: now), "2 h ago")
        XCTAssertEqual(NetworkFormat.age(of: 1_796_570_500 - 3 * 86_400, now: now), "3 d ago")
    }

    func testSignedAmountShowsTheDirection() {
        XCTAssertEqual(NetworkFormat.signedAmount(Decimal(string: "20193460.75529222")!), "+20 193 460,76 DOGE")
        XCTAssertEqual(NetworkFormat.signedAmount(Decimal(string: "-5")!), "-5,00 DOGE")
        XCTAssertEqual(NetworkFormat.signedAmount(0), "0,00 DOGE")
    }
}
