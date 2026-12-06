//
//  SearchQuery.swift
//  DogecoinExplorer
//

import Foundation

/// What the search field of the main screen was given, checked before anything is sent to the API.
enum SearchQuery: Equatable, Sendable {
    /// A Dogecoin address whose checksum is right.
    case address(String)
    /// A block height or "latest".
    case block(BlockID)
    /// 64 hex characters, lowercased: a transaction id or a block hash, `find` tells which.
    case hash(String)

    /// Trims spaces and newlines (pasted text often ends with one) and tells what the text is.
    static func parse(_ text: String?) -> Result<SearchQuery, SearchQueryError> {
        let text = (text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if DogecoinAddress.isValid(text) {
            return .success(.address(text))
        }
        if text.wholeMatch(of: /[0-9a-fA-F]{64}/) != nil {
            return .success(.hash(text.lowercased()))
        }
        if text.wholeMatch(of: /[0-9]{1,9}/) != nil || text.lowercased() == "latest", let id = BlockID(text) {
            return .success(.block(id))
        }
        // about as long as an address: most likely one with a typo
        if (33...35).contains(text.count) {
            return .failure(.invalidAddress)
        }
        return .failure(.unrecognized)
    }
}

enum SearchQueryError: Error, Equatable {
    case invalidAddress
    case unrecognized

    var message: String {
        switch self {
        case .invalidAddress: return "Invalid address format"
        case .unrecognized: return "Enter an address, a transaction hash or a block height"
        }
    }
}
