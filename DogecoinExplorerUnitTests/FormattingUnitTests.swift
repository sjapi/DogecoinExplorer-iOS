//
//  DogeExplorerAppUnitTests.swift
//  DogeExplorerAppUnitTests
//
//  Created by Arseniy Zolotarev on 26.04.2023.
//

import XCTest
@testable import DogecoinExplorer

final class FormattingUnitTests: XCTestCase {
    // MARK: - Extensions Tests
    func testAddressesAreShortenedToSixAndSix() {
        XCTAssertEqual("D5RpQhaVkpHHT4n8HrPahoVWbwmSohNpEt".shortAddress, "D5RpQh…ohNpEt")
        // nothing to cut
        XCTAssertEqual("D5RpQhohNpEt".shortAddress, "D5RpQhohNpEt")
        XCTAssertEqual("".shortAddress, "")
    }
    
    func testHashesAreShortenedToEightAndEight() {
        XCTAssertEqual("ca46963830d638857a50acfaee60191d5ee4dddfd655265d81ee80369c2a2bbd".shortHash, "ca469638…9c2a2bbd")
        // a height or a short id stays whole
        XCTAssertEqual("6477647".shortHash, "6477647")
        XCTAssertEqual("0123456789abcdef".shortHash, "0123456789abcdef")
    }
    
    func testSumFormattingWithFloatPoint() throws {
        // Given
        let givenSum = "105730562.124"
        let expectedResult = "105 730 562,12 DOGE"
        
        // When
        let result = givenSum.formatNumberString()
        
        // Then
        XCTAssertEqual(result, expectedResult)
    }
    
    func testSumFormattingWithoutFloatPoint() throws {
        // Given
        let givenSum = "440"
        let expectedResult = "440,00 DOGE"
        
        // When
        let result = givenSum.formatNumberString()
        
        // Then
        XCTAssertEqual(result, expectedResult)
    }
    
    func testSmallAmountsKeepTheirDecimals() {
        // a fee of 0.00226 DOGE is not "0,00 DOGE"
        XCTAssertEqual("0.00226".formatNumberString(), "0,00226 DOGE")
        XCTAssertEqual("0.00000001".formatNumberString(), "0,00000001 DOGE")
        XCTAssertEqual("-0.5".formatNumberString(), "-0,50 DOGE")
        XCTAssertEqual("0".formatNumberString(), "0,00 DOGE")
        // amounts of 1 DOGE and more keep two decimals
        XCTAssertEqual("1.005".formatNumberString(), "1,00 DOGE")
    }
    
    func testWholeAmountsFromAMillionDropTheirZeroDecimals() {
        // the rule: at least 1 000 000 and whole
        XCTAssertEqual("5256000000".formatNumberString(), "5 256 000 000 DOGE")
        XCTAssertEqual("1000000.00000000".formatNumberString(), "1 000 000 DOGE")
        XCTAssertEqual("-2000000".formatNumberString(), "-2 000 000 DOGE")
        // not whole, or below a million: two decimals as before
        XCTAssertEqual("1000000.5".formatNumberString(), "1 000 000,50 DOGE")
        XCTAssertEqual("27164003668.40".formatNumberString(), "27 164 003 668,40 DOGE")
        XCTAssertEqual("999999".formatNumberString(), "999 999,00 DOGE")
        XCTAssertEqual("10000".formatNumberString(), "10 000,00 DOGE")
    }
    
    func testUnixTimeShortenFormatting() throws {
        // 1386273600 is 2013-12-05 20:00 UTC: the day depends on the time zone, never on the machine
        let utc = TimeZone(identifier: "UTC")!
        let bangkok = TimeZone(identifier: "Asia/Bangkok")!
        
        XCTAssertEqual(1386273600.formatUnixTime(style: .shorten, timeZone: utc), "5 Dec 2013")
        XCTAssertEqual(1386273600.formatUnixTime(style: .shorten, timeZone: bangkok), "6 Dec 2013")
        XCTAssertEqual(1554197040.formatUnixTime(style: .shorten, timeZone: utc), "2 Apr 2019")
    }
    
    func testUnixTimeDateAndTimeFormatting() throws {
        let moscow = TimeZone(identifier: "Europe/Moscow")!
        let bangkok = TimeZone(identifier: "Asia/Bangkok")!
        
        // midnight is 00, not 12; no seconds and no "+0400": the time is the device's own
        XCTAssertEqual(1386273600.formatUnixTime(style: .dateTime, timeZone: moscow), "6 Dec 2013, 00:00")
        XCTAssertEqual(1554197040.formatUnixTime(style: .dateTime, timeZone: moscow), "2 Apr 2019, 12:24")
        // an afternoon time keeps its 24-hour value: no AM/PM marker is shown
        XCTAssertEqual((1554197040 + 4 * 3600).formatUnixTime(style: .dateTime, timeZone: moscow), "2 Apr 2019, 16:24")
        XCTAssertEqual(1795951329.formatUnixTime(style: .dateTime, timeZone: bangkok), "29 Nov 2026, 18:22")
    }
}
