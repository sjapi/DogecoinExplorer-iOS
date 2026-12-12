//
//  SearchResultModel.swift
//  DogecoinExplorer
//
//  GET v3/find?q=
//

import Foundation

/// What a search text turned out to be, and what to open for it.
enum SearchResultModel: Equatable, Sendable {
    case block(BlockID)
    case transaction(String)
    case address(String)
    /// Nothing matches.
    case none
}

extension SearchResultModel: Decodable {
    private enum CodingKeys: String, CodingKey {
        case kind, value
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let kind = try container.decode(String.self, forKey: .kind)
        let value = try container.decodeIfPresent(String.self, forKey: .value)
        switch (kind, value) {
        case ("block", let value?):
            guard let id = BlockID(value) else {
                throw DecodingError.dataCorruptedError(forKey: .value, in: container, debugDescription: "not a block: \(value)")
            }
            self = .block(id)
        case ("transaction", let value?):
            self = .transaction(value)
        case ("address", let value?):
            self = .address(value)
        default:
            self = .none
        }
    }
}
