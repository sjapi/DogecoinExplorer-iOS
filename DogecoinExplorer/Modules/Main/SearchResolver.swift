//
//  SearchResolver.swift
//  DogecoinExplorer
//

import Foundation

/// The screen a search opens, with what it shows already loaded.
enum SearchDestination: Sendable {
    case address(AddressInfoModel)
    case transaction(TransactionInfoModel)
    case block(BlockModel)
}

/// Why a search opened nothing, in words for the user.
struct SearchFailure: Error, Equatable {
    let message: String

    static let nothingFound = SearchFailure(message: "Nothing found")
    static let blockNotFound = SearchFailure(message: "Block not found")
    static let transactionNotFound = SearchFailure(message: "Transaction not found")
}

/// Loads what a checked search text points to. A hash is either a transaction or a block: `find` tells which.
struct SearchResolver: Sendable {
    let networkManager: NetworkManager

    func resolve(_ query: SearchQuery) async throws(SearchFailure) -> SearchDestination {
        switch query {
        case .address(let address):
            return .address(try await load(notFound: nil) { try await networkManager.loadAddressInfo(for: address) })
        case .block(let id):
            return .block(try await load(notFound: .blockNotFound) { try await networkManager.loadBlock(id) })
        case .hash(let hash):
            let result = try await load(notFound: .nothingFound) { try await networkManager.find(hash) }
            switch result {
            case .block(let id):
                return .block(try await load(notFound: .blockNotFound) { try await networkManager.loadBlock(id) })
            case .transaction(let txid):
                return .transaction(try await load(notFound: .transactionNotFound) {
                    try await networkManager.loadTransaction(hash: txid)
                })
            case .address(let address):
                return .address(try await load(notFound: nil) { try await networkManager.loadAddressInfo(for: address) })
            case .none:
                throw .nothingFound
            }
        }
    }
}

private extension SearchResolver {
    /// The API refuses an unknown height with 400 and an unknown hash with 404, both with a reason: either means not found.
    func load<T: Sendable>(notFound: SearchFailure?, _ request: () async throws -> T) async throws(SearchFailure) -> T {
        do {
            return try await request()
        } catch let error as NetworkError {
            switch error {
            case .api, .httpError(statusCode: 400), .httpError(statusCode: 404):
                throw notFound ?? SearchFailure(message: error.description)
            default:
                throw SearchFailure(message: error.description)
            }
        } catch {
            throw SearchFailure(message: "Something went wrong :(")
        }
    }
}
