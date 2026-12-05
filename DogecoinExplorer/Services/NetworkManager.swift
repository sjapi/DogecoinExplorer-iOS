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
    
    private let api: Gabriel
    
    init(api: Gabriel = Gabriel(baseURL: URL(string: "https://dogechain.com/api")!) { $0.timeout = 20 }) {
        self.api = api
    }
    
    func loadBalance(for address: String) async throws -> BalanceModel {
        try await request("v1/address/balance/\(address)")
    }
    
    func loadTransactionsCount(for address: String) async throws -> TransactionsCountModel {
        try await request("v1/address/transaction_count/\(address)")
    }
    
    func loadDetailedTransactionsPage(for address: String, page: Int) async throws -> [TransactionInfoModel] {
        let transactionPage: TransactionsPageModel = try await request("v1/address/transactions/\(address)/\(page)")
        
        // details of every transaction on the page, loaded in parallel
        return try await withThrowingTaskGroup(of: TransactionInfoModel.self) { taskGroup in
            for transaction in transactionPage.transactions {
                taskGroup.addTask {
                    let response: TransactionResponseModel = try await self.request("v3/tx/\(transaction.hash)")
                    return response.data
                }
            }
            var detailedTransactionsPage: [TransactionInfoModel] = []
            for try await transaction in taskGroup {
                detailedTransactionsPage.append(transaction)
            }
            return detailedTransactionsPage
        }
    }
}

// MARK: - Private Generic Request
private extension GabrielNetworkManager {
    func request<T: Decodable>(_ path: String) async throws -> T {
        do {
            return try await api.get(path)
        } catch let error as Gabriel.Error {
            switch error.kind {
            case .http: throw NetworkError.httpError(statusCode: error.status ?? 0)
            case .invalidArgument: throw NetworkError.invalidURL
            default: throw NetworkError.badServerResponse
            }
        } catch is DecodingError {
            throw NetworkError.decodeError
        }
    }
}
