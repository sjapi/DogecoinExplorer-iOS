//
//  FakeNetworkManager.swift
//  DogecoinExplorerUnitTests
//

import Foundation
@testable import DogecoinExplorer

/// A network whose answers each test chooses.
final class FakeNetworkManager: NetworkManager, @unchecked Sendable {
    // MARK: Address
    var summary: (String) async throws -> AddressModel.Summary = { _ in TestData.summary(balance: "1", total: 0) }
    var page: (String, Int) async throws -> [TransactionInfoModel] = { _, _ in [] }
    /// The page the API says it answered: it gives the last page for any page past the end.
    var answeredPage: (Int) -> Int = { $0 }
    var address: (String, Int) async throws -> AddressModel = { _, _ in throw NetworkError.badServerResponse }
    var transaction: (String) async throws -> TransactionInfoModel = { _ in throw NetworkError.badServerResponse }

    // MARK: Network
    var networkStatus: () async throws -> NetworkStatusModel = { throw NetworkError.badServerResponse }
    var fees: () async throws -> FeesModel = { throw NetworkError.badServerResponse }
    var supply: () async throws -> SupplyModel = { throw NetworkError.badServerResponse }
    // MARK: Blocks
    var block: (BlockID) async throws -> BlockModel = { _ in throw NetworkError.badServerResponse }
    var latestBlocks: () async throws -> [BlockSummaryModel] = { throw NetworkError.badServerResponse }
    // MARK: Search & addresses
    var search: (String) async throws -> SearchResultModel = { _ in .none }
    var richList: (Int) async throws -> RichListModel = { _ in throw NetworkError.badServerResponse }
    var labels: ([String]) async throws -> [String: AddressLabelModel] = { _ in [:] }
    // MARK: Charts
    var chart: (ChartSeries, ChartInterval) async throws -> ChartModel = { _, _ in throw NetworkError.badServerResponse }

    private let lock = NSLock()
    private var _requestedPages: [Int] = []
    var requestedPages: [Int] { lock.withLock { _requestedPages } }

    func loadAddressInfo(for address: String, page: Int) async throws -> AddressInfoModel {
        lock.withLock { _requestedPages.append(page) }
        async let summary = self.summary(address)
        async let transactions = self.page(address, page)
        return try await AddressInfoModel(address: address, summary: summary, page: answeredPage(page),
                                          loadedTransactions: transactions)
    }

    func loadAddress(_ address: String, page: Int) async throws -> AddressModel {
        try await self.address(address, page)
    }

    func loadTransaction(hash: String) async throws -> TransactionInfoModel {
        try await transaction(hash)
    }

    func loadNetworkStatus() async throws -> NetworkStatusModel { try await networkStatus() }

    func loadFees() async throws -> FeesModel { try await fees() }

    func loadSupply() async throws -> SupplyModel { try await supply() }

    func loadBlock(_ id: BlockID) async throws -> BlockModel { try await block(id) }

    func loadLatestBlocks() async throws -> [BlockSummaryModel] { try await latestBlocks() }

    func find(_ text: String) async throws -> SearchResultModel { try await search(text) }

    func loadRichList(page: Int) async throws -> RichListModel { try await richList(page) }

    func loadLabels(for addresses: [String]) async throws -> [String: AddressLabelModel] { try await labels(addresses) }

    func loadChart(_ series: ChartSeries, interval: ChartInterval) async throws -> ChartModel {
        try await chart(series, interval)
    }
}

enum TestData {
    static let address = "DH5yaieqoZN36fDVciNyRueRGvGLR3mr7L"
    static let other = "D7JeqAsJ9Vie3VnpticCJ2N9s2RJQQjgiG"

    static func summary(balance: String, unconfirmed: String = "0", total: Int) -> AddressModel.Summary {
        AddressModel.Summary(
            txsSent: 0, txsReceived: total, txsTotal: total,
            confirmedBalance: Decimal(string: balance)!, unconfirmedBalance: Decimal(string: unconfirmed)!,
            confirmedReceived: Decimal(string: balance)!
        )
    }

    /// A transaction moving `inputs` from and `outputs` to the given addresses.
    static func transaction(_ hash: String, time: Int? = 1_700_000_000, confirmations: Int? = nil,
                            inputs: [(String, String)] = [], outputs: [(String, String)] = []) -> TransactionInfoModel {
        let ins = inputs.map { #"{"address":"\#($0.0)","value":"\#($0.1)"}"# }.joined(separator: ",")
        let outs = outputs.map { #"{"address":"\#($0.0)","value":"\#($0.1)"}"# }.joined(separator: ",")
        let timeField = time.map { #""time":\#($0),"# } ?? ""
        let confirmationsField = confirmations.map { #""confirmations":\#($0),"# } ?? ""
        let json = #"{"transaction":{"hash":"\#(hash)",\#(timeField)\#(confirmationsField)"inputs":[\#(ins)],"outputs":[\#(outs)]}}"#
        return try! JSONDecoder().decode(TransactionInfoModel.self, from: Data(json.utf8))
    }

    /// A block at `height` holding `txs`, the coinbase first.
    static func block(height: Int, txs: [String] = ["coinbase"], hash: String = "blockhash",
                      previous: String? = "previoushash", next: String? = "nexthash") -> BlockModel {
        BlockModel(hash: hash, height: height, previousBlockHash: previous, nextBlockHash: next, isOrphan: false,
                   difficulty: Decimal(string: "12345678.5")!, time: 1_700_000_000, confirmations: 10,
                   merkleRoot: "merkleroot", txCount: txs.count, txs: txs, reward: 10_000, fees: Decimal(string: "0.5")!,
                   valueOut: 10_000, version: 6422788, nonce: 0, bits: "1a00d3ab", size: 1_234, weight: nil, price: nil)
    }

    static func transactions(_ range: Range<Int>, time: (Int) -> Int = { 1_700_000_000 - $0 }) -> [TransactionInfoModel] {
        range.map { transaction("h\($0)", time: time($0), outputs: [(address, "1")]) }
    }
}

