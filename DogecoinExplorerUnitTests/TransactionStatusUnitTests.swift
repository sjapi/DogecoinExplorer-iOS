//
//  TransactionStatusUnitTests.swift
//  DogecoinExplorerUnitTests
//

import XCTest
@testable import DogecoinExplorer

final class TransactionStatusUnitTests: XCTestCase {
    private let me = TestData.address
    private let other = TestData.other

    // MARK: - Direction
    func testOnlyAnOutputToTheAddressIsReceived() {
        let tx = TestData.transaction("t", inputs: [(other, "10")], outputs: [(me, "4"), (other, "5.9")])
        XCTAssertEqual(tx.direction(for: me), .received)
    }

    func testSpendingToSomeoneElseIsSentEvenWithChange() {
        let tx = TestData.transaction("t", inputs: [(me, "10")], outputs: [(other, "4"), (me, "5.9")])
        XCTAssertEqual(tx.direction(for: me), .sent)
    }

    func testEveryOutputBackToTheAddressIsASelfTransfer() {
        let tx = TestData.transaction("t", inputs: [(me, "10")], outputs: [(me, "9.9")])
        XCTAssertEqual(tx.direction(for: me), .selfTransfer)
    }

    func testAnAddressNotInTheTransactionIsUnrelated() {
        let tx = TestData.transaction("t", inputs: [(other, "10")], outputs: [(other, "9.9")])
        XCTAssertEqual(tx.direction(for: me), .unrelated)
        XCTAssertEqual(tx.direction(for: nil), .unrelated)
    }

    // MARK: - Confirmations
    func testNoConfirmationsIsPending() {
        let status = TestData.transaction("t", confirmations: 0).confirmationStatus
        XCTAssertEqual(status, .pending)
        XCTAssertTrue(status.isPending)
        XCTAssertEqual(status.progress, 0)
    }

    func testFewerThanSixConfirmationsIsStillConfirming() {
        let status = TestData.transaction("t", confirmations: 3).confirmationStatus
        XCTAssertEqual(status, .confirming(3))
        XCTAssertFalse(status.isPending)
        XCTAssertEqual(status.progress, 0.5, accuracy: 0.0001)
    }

    func testSixOrMoreConfirmationsIsConfirmed() {
        XCTAssertEqual(TestData.transaction("t", confirmations: 6).confirmationStatus, .confirmed(6))
        XCTAssertEqual(TestData.transaction("t", confirmations: 9757).confirmationStatus.progress, 1)
    }

    func testUnknownConfirmationsFollowTheBlock() throws {
        let pending: TransactionResponseModel = try JSONDecoder().decode(
            TransactionResponseModel.self, from: Data(DogeChainFixtures.file("v3-tx-pending").utf8))
        XCTAssertEqual(pending.data.confirmationStatus, .pending)
        // no count and no block: nothing says it was mined
        XCTAssertEqual(TestData.transaction("t").confirmationStatus, .pending)
    }
}
