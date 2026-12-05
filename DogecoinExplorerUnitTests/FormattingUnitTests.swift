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
    func testShortenAddress() throws {
        // Given
        let givenAddress = "D5RpQhaVkpHHT4n8HrPahoVWbwmSohNpEt"
        let expectedResult = "D5RpQh...ohNpEt"
        
        // When
        let result = givenAddress.shorten(prefix: 6, suffix: 6)
        
        // Then
        XCTAssertEqual(result, expectedResult)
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
    
    func testUnixTimeShortenFormatting() throws {
        // 1386273600 is 2013-12-05 20:00 UTC: the day depends on the time zone, never on the machine
        let utc = TimeZone(identifier: "UTC")!
        let bangkok = TimeZone(identifier: "Asia/Bangkok")!
        
        XCTAssertEqual(1386273600.formatUnixTime(style: .shorten, timeZone: utc), "5 Dec 2013")
        XCTAssertEqual(1386273600.formatUnixTime(style: .shorten, timeZone: bangkok), "6 Dec 2013")
        XCTAssertEqual(1554197040.formatUnixTime(style: .shorten, timeZone: utc), "2 Apr 2019")
    }
    
    func testUnixTimeDetailedFormatting() throws {
        let moscow = TimeZone(identifier: "Europe/Moscow")!
        
        // midnight is 00, not 12
        XCTAssertEqual(1386273600.formatUnixTime(style: .detailed, timeZone: moscow), "2013-12-06 00:00:00 +0400")
        XCTAssertEqual(1554197040.formatUnixTime(style: .detailed, timeZone: moscow), "2019-04-02 12:24:00 +0300")
        // an afternoon time keeps its 24-hour value: no AM/PM marker is shown
        XCTAssertEqual((1554197040 + 4 * 3600).formatUnixTime(style: .detailed, timeZone: moscow), "2019-04-02 16:24:00 +0300")
    }
}
