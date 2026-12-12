//
//  SearchQueryUnitTests.swift
//  DogecoinExplorerUnitTests
//

import XCTest
@testable import DogecoinExplorer

final class SearchQueryUnitTests: XCTestCase {
    private let txHash = "CA46963830d638857a50acfaee60191d5ee4dddfd655265d81ee80369c2a2bbd"

    func testValidAddressIsAnAddress() {
        XCTAssertEqual(SearchQuery.parse(TestData.address), .success(.address(TestData.address)))
    }

    func testPastedTextIsTrimmed() {
        XCTAssertEqual(SearchQuery.parse(" \(TestData.address)\n"), .success(.address(TestData.address)))
        XCTAssertEqual(SearchQuery.parse("6000000\n"), .success(.block(.height(6_000_000))))
    }

    func testDigitsAreABlockHeight() {
        XCTAssertEqual(SearchQuery.parse("0"), .success(.block(.height(0))))
        XCTAssertEqual(SearchQuery.parse("6487390"), .success(.block(.height(6_487_390))))
        XCTAssertEqual(SearchQuery.parse("Latest"), .success(.block(.latest)))
    }

    func testSixtyFourHexCharactersAreAHashOfATransactionOrABlock() {
        XCTAssertEqual(SearchQuery.parse(txHash), .success(.hash(txHash.lowercased())))
    }

    func testAddressWithAWrongChecksumIsAnInvalidAddress() {
        for text in ["DH5yaieqoZN36fDVciNyRueRGvGLR3mr7M", "D" + String(repeating: "0", count: 33),
                     "DH5yaieqoZN36fDVciNyRueRGvGLR3m/7L", "XH5yaieqoZN36fDVciNyRueRGvGLR3mr7L"] {
            XCTAssertEqual(SearchQuery.parse(text), .failure(.invalidAddress), text)
        }
    }

    func testAnythingElseIsRejected() {
        for text in ["", "  \n", "hello", String(txHash.dropLast()), txHash + "0", "-5", "12345678901", "g" + txHash.dropFirst()] {
            XCTAssertEqual(SearchQuery.parse(text), .failure(.unrecognized), text)
        }
        XCTAssertEqual(SearchQuery.parse(nil), .failure(.unrecognized))
    }

    func testErrorsSayWhatTheFieldTakes() {
        XCTAssertEqual(SearchQueryError.invalidAddress.message, "Invalid address format")
        XCTAssertEqual(SearchQueryError.unrecognized.message, "Enter an address, a transaction hash or a block height")
    }
}
