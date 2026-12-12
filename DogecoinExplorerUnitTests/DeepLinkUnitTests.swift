//
//  DeepLinkUnitTests.swift
//  DogecoinExplorerUnitTests
//
//  The links widgets open the app with.
//

import XCTest
@testable import DogecoinExplorer

final class DeepLinkUnitTests: XCTestCase {
    private func link(_ text: String) -> DeepLink? {
        DeepLink(url: URL(string: text)!)
    }

    func testParsesAnAddressLink() {
        XCTAssertEqual(link("dogeexplorer://address/\(TestData.address)"), .address(TestData.address))
    }

    func testParsesThePortfolioAndPriceLinks() {
        XCTAssertEqual(link("dogeexplorer://portfolio"), .portfolio)
        XCTAssertEqual(link("dogeexplorer://price"), .price)
        XCTAssertEqual(link("DogeExplorer://price/"), .price)
    }

    func testRejectsOtherSchemesHostsAndBadAddresses() {
        XCTAssertNil(link("https://address/\(TestData.address)"))
        XCTAssertNil(link("dogeexplorer://wallet/\(TestData.address)"))
        XCTAssertNil(link("dogeexplorer://address"))
        XCTAssertNil(link("dogeexplorer://address/DH5yaieqoZN36fDVciNyRueRGvGLR3mr7X"))
        XCTAssertNil(link("dogeexplorer://address/\(TestData.address)/extra"))
    }

    func testURLParsesBackToTheSameLink() {
        for link in [DeepLink.address(TestData.address), .portfolio, .price] {
            XCTAssertEqual(DeepLink(url: link.url), link)
        }
        XCTAssertEqual(DeepLink.address(TestData.address).url.absoluteString, "dogeexplorer://address/\(TestData.address)")
    }
}
