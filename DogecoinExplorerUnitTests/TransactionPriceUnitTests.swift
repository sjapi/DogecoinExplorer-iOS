//
//  TransactionPriceUnitTests.swift
//  DogecoinExplorerUnitTests
//

import XCTest
@testable import DogecoinExplorer

@MainActor
final class TransactionPriceUnitTests: XCTestCase {
    private func model(price: String?) -> TransactionInfoModel {
        let priceField = price.map { #","price":{"value":"\#($0)","currency":"USD"}"# } ?? ""
        let json = #"""
        {"transaction":{"hash":"h","time":1795951329,"inputs_n":1,"inputs_value":"15.31194000","outputs_n":2,
         "outputs_value":"15.30968000","fee":"0.00226000"\#(priceField),"inputs":[],"outputs":[]}}
        """#
        return try! JSONDecoder().decode(TransactionInfoModel.self, from: Data(json.utf8))
    }

    private func value(of kind: TransactionDetailRow.Kind, price: String?) -> String {
        let sut = TransactionInfoViewModelImpl(model: model(price: price), networkManager: FakeNetworkManager())
        let section = TransactionInfoSection.details.rawValue
        return (0..<sut.numberOfRows(in: section)).map { sut.detailRow(at: $0) }.first { $0.kind == kind }?.value ?? ""
    }

    func testPriceAtTheTimeIsDecoded() {
        XCTAssertEqual(model(price: "0.05559070").transaction.price, PriceModel(value: Decimal(string: "0.0555907")!, currency: "USD"))
    }

    func testTotalOutIsAlsoInDollarsOfThatTime() {
        // 15.30968 DOGE at 0.0555907 USD = 0.851...
        XCTAssertEqual(value(of: .totalOut, price: "0.05559070"), "15,31 DOGE\n≈ 0,8511 USD at the time")
    }

    func testFeeIsAlsoInDollarsOfThatTime() {
        XCTAssertEqual(value(of: .fee, price: "0.05559070"), "0,00226 DOGE\n≈ 0,0001 USD at the time")
    }

    func testWithoutPriceOnlyDoge() {
        XCTAssertEqual(value(of: .totalOut, price: nil), "15,31 DOGE")
    }
}
