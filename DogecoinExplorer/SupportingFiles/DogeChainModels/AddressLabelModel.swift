//
//  AddressLabelModel.swift
//  DogecoinExplorer
//
//  GET v3/labels?a=…&a=…
//

import Foundation

/// The name of a payout address, from the mining pools' own coinbase tags.
struct AddressLabelModel: Equatable, Sendable, Decodable {
    let address: String
    /// Nil when pools' tags conflict (`conflict` is true).
    let label: String?
    /// "mining_pool" so far.
    let kind: String?
    /// Where the name comes from, such as "parent_coinbase_tag".
    let source: String?
    let conflict: Bool
}

/// The `data` of v3/labels: labels by address, addresses without a name left out.
struct AddressLabelsModel: Decodable, Sendable {
    let labels: [String: AddressLabelModel]
}
