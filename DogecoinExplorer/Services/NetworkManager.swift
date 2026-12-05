//
//  NetworkManager.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 15.04.2023.
//

import Foundation
import GabrielNet

protocol NetworkManager {
    func loadBalance(for address: String) async throws -> BalanceModel
    
    func loadTransactionsCount(for address: String) async throws -> TransactionsCountModel
    
    /// The transactions of one page of the address's history, in the order the API lists them.
    func loadDetailedTransactionsPage(for address: String, page: Int) async throws -> [TransactionInfoModel]
}

extension NetworkManager {
    /// The balance, the transaction count and the first page, loaded together.
    func loadAddressInfo(for address: String) async throws -> AddressInfoModel {
        async let balance = loadBalance(for: address)
        async let count = loadTransactionsCount(for: address)
        async let firstPage = loadDetailedTransactionsPage(for: address, page: 1)
        return try await AddressInfoModel(
            address: address,
            balanceModel: balance,
            transactionsCountModel: count,
            loadedTransactions: firstPage
        )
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

    func loadBalance(for address: String) async throws -> BalanceModel {
        try await request("v1/address/balance/\(address)")
    }
    
    func loadTransactionsCount(for address: String) async throws -> TransactionsCountModel {
        try await request("v1/address/transaction_count/\(address)")
    }
    
    func loadDetailedTransactionsPage(for address: String, page: Int) async throws -> [TransactionInfoModel] {
        let transactionPage: TransactionsPageModel = try await request("v1/address/transactions/\(address)/\(page)")
        let hashes = transactionPage.transactions.map(\.hash)

        // details of every transaction on the page, a few at a time, put back in the order of the list
        return try await withThrowingTaskGroup(of: (Int, TransactionInfoModel).self) { taskGroup in
            var details = [TransactionInfoModel?](repeating: nil, count: hashes.count)
            var next = 0
            func addTask() {
                let index = next
                next += 1
                taskGroup.addTask {
                    let response: TransactionResponseModel = try await self.request("v3/tx/\(hashes[index])")
                    return (index, response.data)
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
    }
}

// MARK: - Private Generic Request
private extension GabrielNetworkManager {
    /// The API answers some errors with `{"success": 0, "error": "..."}`.
    struct APIErrorModel: Decodable {
        let success: Int?
        let error: String?
    }

    func request<T: Decodable>(_ path: String) async throws -> T {
        let response: Gabriel.Response
        do {
            response = try await api.get(path)
        } catch let error as Gabriel.Error {
            switch error.kind {
            case .http: throw NetworkError.httpError(statusCode: error.status ?? 0)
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
