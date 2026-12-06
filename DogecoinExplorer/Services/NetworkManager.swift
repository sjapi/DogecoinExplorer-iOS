//
//  NetworkManager.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 15.04.2023.
//

import Foundation
import GabrielNet

protocol NetworkManager: Sendable {
    // MARK: Address
    /// One page of an address (`page` from 1): its totals and the page's transactions with every detail.
    func loadAddressInfo(for address: String, page: Int) async throws -> AddressInfoModel

    /// One page of an address as the API gives it: totals and up to 10 transactions in brief.
    func loadAddress(_ address: String, page: Int) async throws -> AddressModel

    // MARK: Transaction
    /// A transaction with its inputs and outputs.
    func loadTransaction(hash: String) async throws -> TransactionInfoModel

    // MARK: Network
    /// The chain tip, hashrate, mempool and the DOGE price in US dollars (v3/network).
    func loadNetworkStatus() async throws -> NetworkStatusModel

    /// What it costs to send DOGE now: fee rates, a suggested fee and the mempool (v3/fees).
    func loadFees() async throws -> FeesModel

    /// How many DOGE exist and the yearly inflation (v3/supply).
    func loadSupply() async throws -> SupplyModel

    // MARK: Blocks
    /// A block by height, hash or `.latest`, with its transaction ids (v3/block/{id}).
    func loadBlock(_ id: BlockID) async throws -> BlockModel

    /// The 10 newest blocks, newest first (v3/blocks/latest).
    func loadLatestBlocks() async throws -> [BlockSummaryModel]
}

extension NetworkManager {
    /// The totals and the first page of an address.
    func loadAddressInfo(for address: String) async throws -> AddressInfoModel {
        try await loadAddressInfo(for: address, page: 1)
    }
}

/// Talks to the dogechain.com API through Gabriel (https://github.com/sjapi/Gabriel).
final class GabrielNetworkManager: NetworkManager {
    static let shared = GabrielNetworkManager()

    /// Transaction details requested at the same time: a page of 10 does not hit the API's rate limit at once.
    static let maxParallelRequests = 4

    private let api: Gabriel

    init(api: Gabriel = makeAPI()) {
        self.api = api
    }

    /// The client the app uses; tests pass a transport that answers instead of the network.
    static func makeAPI(transport: Gabriel.Transport? = nil) -> Gabriel {
        Gabriel(baseURL: URL(string: "https://dogechain.com/api")!) {
            $0.timeout = 20
            // one more try for a flaky answer, and no waiting behind a long Retry-After with the spinner on
            $0.retry = Gabriel.Retry(limit: 1, baseDelay: 0.3, maxRetryAfter: 5)
            $0.transport = transport
        }
    }

    func loadAddress(_ address: String, page: Int) async throws -> AddressModel {
        try await data("v3/address/\(address)", query: ["page": page])
    }

    func loadTransaction(hash: String) async throws -> TransactionInfoModel {
        try await data("v3/tx/\(hash)")
    }

    func loadNetworkStatus() async throws -> NetworkStatusModel {
        try await data("v3/network")
    }

    func loadFees() async throws -> FeesModel {
        try await data("v3/fees")
    }

    func loadSupply() async throws -> SupplyModel {
        try await data("v3/supply")
    }

    func loadBlock(_ id: BlockID) async throws -> BlockModel {
        try await data("v3/block/\(id.pathComponent)")
    }

    func loadLatestBlocks() async throws -> [BlockSummaryModel] {
        let latest: LatestBlocksModel = try await data("v3/blocks/latest")
        return latest.blocks
    }

    func loadAddressInfo(for address: String, page: Int) async throws -> AddressInfoModel {
        let addressPage = try await loadAddress(address, page: page)
        let hashes = addressPage.transactions.map(\.hash)

        // the brief list has no inputs and outputs: details of every transaction, a few at a time, in the order of the list
        let details = try await withThrowingTaskGroup(of: (Int, TransactionInfoModel).self) { taskGroup in
            var details = [TransactionInfoModel?](repeating: nil, count: hashes.count)
            var next = 0
            func addTask() {
                let index = next
                next += 1
                taskGroup.addTask {
                    (index, try await self.loadTransaction(hash: hashes[index]))
                }
            }
            while next < min(Self.maxParallelRequests, hashes.count) {
                addTask()
            }
            while let (index, transaction) = try await taskGroup.next() {
                details[index] = transaction
                if next < hashes.count {
                    addTask()
                }
            }
            return details.compactMap { $0 }
        }
        return AddressInfoModel(address: address, summary: addressPage.summary, page: addressPage.page,
                                loadedTransactions: details)
    }
}

// MARK: - Private Generic Request
private extension GabrielNetworkManager {
    /// The API answers some errors with `{"success": 0, "error": "..."}`.
    struct APIErrorModel: Decodable {
        let success: Int?
        let error: String?
    }

    /// The `data` of a v3 answer.
    func data<T: Decodable & Sendable>(_ path: String, query: Gabriel.Query = [:]) async throws -> T {
        let response: V3Response<T> = try await request(path, query: query)
        return response.data
    }

    func request<T: Decodable>(_ path: String, query: Gabriel.Query = [:]) async throws -> T {
        let response: Gabriel.Response
        do {
            response = try await api.get(path, query: query)
        } catch let error as Gabriel.Error {
            switch error.kind {
            case .http:
                // a refused v3 request says why ("invalid address"); a rate limit stays an HTTP error
                if error.status != 429, let body = error.response?.body,
                   let failure = try? api.configuration.decoder.decode(V3Failure.self, from: body),
                   failure.status == "fail", !failure.data.errorMessage.isEmpty {
                    throw NetworkError.api(message: failure.data.errorMessage)
                }
                throw NetworkError.httpError(statusCode: error.status ?? 0)
            case .connect, .resolve: throw NetworkError.noConnection
            case .timeout: throw NetworkError.timeout
            case .invalidArgument: throw NetworkError.invalidURL
            default: throw NetworkError.badServerResponse
            }
        }

        let decoder = api.configuration.decoder
        do {
            return try decoder.decode(T.self, from: response.body)
        } catch {
            if let apiError = try? decoder.decode(APIErrorModel.self, from: response.body),
               apiError.success == 0, let message = apiError.error, !message.isEmpty {
                throw NetworkError.api(message: message)
            }
            throw NetworkError.decodeError
        }
    }
}
