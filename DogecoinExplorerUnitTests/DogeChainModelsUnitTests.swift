//
//  DogeChainModelsUnitTests.swift
//  DogecoinExplorerUnitTests
//

import XCTest
@testable import DogecoinExplorer

/// Real responses from dogechain.com, saved in December 2026.
enum DogeChainFixtures {
    static let address = "DH5yaieqoZN36fDVciNyRueRGvGLR3mr7L"
    static let hash = "ca46963830d638857a50acfaee60191d5ee4dddfd655265d81ee80369c2a2bbd"

    /// A saved v3 answer from Fixtures/<name>.json, trimmed to a few items where the list was long.
    static func file(_ name: String) -> String {
        let url = Bundle(for: DogeChainModelsUnitTests.self).url(forResource: name, withExtension: "json")!
        return try! String(contentsOf: url, encoding: .utf8)
    }

    static let transaction = #"{"data":{"explain":{"headline":"D7JeqAsJ9Vie3VnpticCJ2N9s2RJQQjgiG sent 15.31 DOGE to 2 addresses","detail":"The sender spent one coin worth 15.31 DOGE. The network fee was 0.00226 DOGE.","sent":"15.30968000","change":"0.00000000","fee":"0.00226000","change_outputs":[]},"transaction":{"hash":"ca46963830d638857a50acfaee60191d5ee4dddfd655265d81ee80369c2a2bbd","confirmations":7472,"size":225,"version":1,"locktime":6477645,"block_hash":"b76f98ac63cecb07e3f79d6a0f636e7d7fb57e8b004aa8e2ad25c71a5621f38c","block_height":6477647,"time":1795951329,"inputs_n":1,"inputs_value":"15.31194000","outputs_n":2,"outputs_value":"15.30968000","fee":"0.00226000","price":{"value":"0.05559070","currency":"USD"},"inputs":[{"index":0,"value":"15.31194000","address":"D7JeqAsJ9Vie3VnpticCJ2N9s2RJQQjgiG","previous_output":{"hash":"e7427cc2b0ab58881a17ea1a5aaff34a4fc83eb698c0d600ddeffeb70d6afa53","index":0}}],"outputs":[{"index":0,"value":"15.28968000","address":"DMMZ1Qm3sU6LM2GZCH5UzojRZA8SFjPDBH","type":"pubkeyhash","spent":{"hash":"749939cf6f8425d4014dd3c3eff8d83890bcf69bc973bef62591df1aec2f1143","index":0},"is_change":null},{"index":1,"value":"0.02000000","address":"DH5yaieqoZN36fDVciNyRueRGvGLR3mr7L","type":"pubkeyhash","spent":null,"is_change":null}]},"warnings":[]},"status":"success"}"#
}

final class DogeChainModelsUnitTests: XCTestCase {
    private func decode<T: Decodable>(_ json: String) throws -> T {
        try JSONDecoder().decode(T.self, from: Data(json.utf8))
    }

    func testAddressPage() throws {
        let model: V3Response<AddressModel> = try decode(DogeChainFixtures.file("v3-address"))
        let page = model.data
        XCTAssertEqual(page.address, DogeChainFixtures.address)
        XCTAssertNil(page.label)
        XCTAssertEqual(page.page, 1)
        XCTAssertEqual(page.summary.txsSent, 100)
        XCTAssertEqual(page.summary.txsReceived, 1404)
        XCTAssertEqual(page.summary.txsTotal, 1488)
        XCTAssertEqual(page.summary.confirmedBalance, Decimal(string: "62235.38467666"))
        XCTAssertEqual(page.summary.unconfirmedBalance, 0)
        XCTAssertEqual(page.summary.confirmedReceived, Decimal(string: "55812863335.13200844"))
        let first = try XCTUnwrap(page.transactions.first)
        XCTAssertEqual(first.hash, DogeChainFixtures.hash)
        XCTAssertEqual(first.valueReceived, Decimal(string: "0.02"))
        XCTAssertEqual(first.valueSent, 0)
        XCTAssertEqual(first.balanceChange, Decimal(string: "0.02"))
        XCTAssertEqual(first.time, 1795951329)
        XCTAssertEqual(first.block, 6477647)
        XCTAssertEqual(first.price, PriceModel(value: Decimal(string: "0.0555907")!, currency: "USD"))
    }

    func testAmountIsExactAndRejectsGarbage() throws {
        struct Box: Decodable { let amount: Decimal
            enum CodingKeys: CodingKey { case amount }
            init(from decoder: Decoder) throws {
                amount = try decoder.container(keyedBy: CodingKeys.self).decodeAmount(forKey: .amount)
            }
        }
        let box: Box = try decode(#"{"amount":"0.10000001"}"#)
        XCTAssertEqual(box.amount, Decimal(string: "0.10000001"))
        XCTAssertThrowsError(try decode(#"{"amount":"12abc"}"#) as Box)
        XCTAssertThrowsError(try decode(#"{"amount":12.5}"#) as Box)
    }

    func testTransactionFromTheV3Endpoint() throws {
        let model: TransactionResponseModel = try decode(DogeChainFixtures.transaction)
        let transaction = model.data.transaction
        XCTAssertEqual(transaction.hash, DogeChainFixtures.hash)
        XCTAssertEqual(transaction.inputsN, 1)
        XCTAssertEqual(transaction.outputsN, 2)
        XCTAssertEqual(transaction.fee, "0.00226000")
        XCTAssertEqual(transaction.inputs?.first?.address, "D7JeqAsJ9Vie3VnpticCJ2N9s2RJQQjgiG")
        XCTAssertEqual(transaction.outputs?.count, 2)
    }

    func testTransactionKnowsItsBlockHeight() throws {
        let model: TransactionResponseModel = try decode(DogeChainFixtures.transaction)
        XCTAssertEqual(model.data.transaction.blockHeight, 6477647)
        XCTAssertEqual(model.data.transaction.confirmations, 7472)
    }

    func testTransactionInTheMempoolHasNoBlock() throws {
        let model: TransactionResponseModel = try decode(DogeChainFixtures.file("v3-tx-pending"))
        let transaction = model.data.transaction
        XCTAssertNil(transaction.blockHeight)
        XCTAssertNil(transaction.blockHash)
        XCTAssertEqual(transaction.confirmations, 0)
        XCTAssertEqual(transaction.size, 850)
    }
}
