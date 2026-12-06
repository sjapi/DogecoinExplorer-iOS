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

    static let balance = #"{"balance":"62235.38467666","confirmed":"62235.38467666","success":1,"unconfirmed":"0.00000000"}"#
    static let transactionCount = #"{"success":1,"transaction_count":{"received":1404,"sent":100,"total":1488}}"#
    static let transactionsPage = #"{"success":1,"transactions":[{"block":6477647,"hash":"ca46963830d638857a50acfaee60191d5ee4dddfd655265d81ee80369c2a2bbd","price":"0.05559070","time":1795951329,"value":"0.02000000"}]}"#
    static let transaction = #"{"data":{"explain":{"headline":"D7JeqAsJ9Vie3VnpticCJ2N9s2RJQQjgiG sent 15.31 DOGE to 2 addresses","detail":"The sender spent one coin worth 15.31 DOGE. The network fee was 0.00226 DOGE.","sent":"15.30968000","change":"0.00000000","fee":"0.00226000","change_outputs":[]},"transaction":{"hash":"ca46963830d638857a50acfaee60191d5ee4dddfd655265d81ee80369c2a2bbd","confirmations":7472,"size":225,"version":1,"locktime":6477645,"block_hash":"b76f98ac63cecb07e3f79d6a0f636e7d7fb57e8b004aa8e2ad25c71a5621f38c","block_height":6477647,"time":1795951329,"inputs_n":1,"inputs_value":"15.31194000","outputs_n":2,"outputs_value":"15.30968000","fee":"0.00226000","price":{"value":"0.05559070","currency":"USD"},"inputs":[{"index":0,"value":"15.31194000","address":"D7JeqAsJ9Vie3VnpticCJ2N9s2RJQQjgiG","previous_output":{"hash":"e7427cc2b0ab58881a17ea1a5aaff34a4fc83eb698c0d600ddeffeb70d6afa53","index":0}}],"outputs":[{"index":0,"value":"15.28968000","address":"DMMZ1Qm3sU6LM2GZCH5UzojRZA8SFjPDBH","type":"pubkeyhash","spent":{"hash":"749939cf6f8425d4014dd3c3eff8d83890bcf69bc973bef62591df1aec2f1143","index":0},"is_change":null},{"index":1,"value":"0.02000000","address":"DH5yaieqoZN36fDVciNyRueRGvGLR3mr7L","type":"pubkeyhash","spent":null,"is_change":null}]},"warnings":[]},"status":"success"}"#
}

final class DogeChainModelsUnitTests: XCTestCase {
    private func decode<T: Decodable>(_ json: String) throws -> T {
        try JSONDecoder().decode(T.self, from: Data(json.utf8))
    }

    func testBalance() throws {
        let model: BalanceModel = try decode(DogeChainFixtures.balance)
        XCTAssertEqual(model.balance, "62235.38467666")
        XCTAssertEqual(model.unconfirmed, "0.00000000")
    }

    func testTransactionsCount() throws {
        let model: TransactionsCountModel = try decode(DogeChainFixtures.transactionCount)
        XCTAssertEqual(model.info.total, 1488)
        XCTAssertEqual(model.info.sent, 100)
    }

    func testTransactionsPage() throws {
        let model: TransactionsPageModel = try decode(DogeChainFixtures.transactionsPage)
        XCTAssertEqual(model.transactions.map(\.hash), [DogeChainFixtures.hash])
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
}
