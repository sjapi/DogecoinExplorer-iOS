//
//  AddressModel.swift
//  DogecoinExplorer
//
//  GET v3/address/{address}?page=N
//

import Foundation

/// One page of an address: its totals and up to 10 transactions in brief, newest first.
struct AddressModel: Decodable, Sendable {
    let address: String
    /// A known owner, such as a mining pool.
    let label: String?
    /// The page answered: the API gives the last page for any page past the end.
    let page: Int
    let summary: Summary
    let transactions: [Transaction]

    struct Summary: Equatable, Sendable {
        let txsSent: Int
        let txsReceived: Int
        let txsTotal: Int
        let confirmedBalance: Decimal
        /// Negative for an unconfirmed spend.
        let unconfirmedBalance: Decimal
        let confirmedReceived: Decimal

        /// What the address holds counting the transactions not mined yet.
        var balance: Decimal { confirmedBalance + unconfirmedBalance }
    }

    struct Transaction: Equatable, Sendable {
        let hash: String
        let valueSent: Decimal
        let valueReceived: Decimal
        /// Received minus sent, for this address.
        let balanceChange: Decimal
        let time: Int
        /// Nil while in the mempool.
        let block: Int?
        let price: PriceModel?
    }
}

extension AddressModel.Summary: Decodable {
    private enum CodingKeys: String, CodingKey {
        case txsSent = "txs_sent", txsReceived = "txs_received", txsTotal = "txs_total"
        case confirmedBalance = "confirmed_balance", unconfirmedBalance = "unconfirmed_balance"
        case confirmedReceived = "confirmed_received"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        txsSent = try container.decode(Int.self, forKey: .txsSent)
        txsReceived = try container.decode(Int.self, forKey: .txsReceived)
        txsTotal = try container.decode(Int.self, forKey: .txsTotal)
        confirmedBalance = try container.decodeAmount(forKey: .confirmedBalance)
        unconfirmedBalance = try container.decodeAmount(forKey: .unconfirmedBalance)
        confirmedReceived = try container.decodeAmount(forKey: .confirmedReceived)
    }
}

extension AddressModel.Transaction: Decodable {
    private enum CodingKeys: String, CodingKey {
        case hash, time, block, price
        case valueSent = "value_sent", valueReceived = "value_received", balanceChange = "balance_change"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        hash = try container.decode(String.self, forKey: .hash)
        valueSent = try container.decodeAmount(forKey: .valueSent)
        valueReceived = try container.decodeAmount(forKey: .valueReceived)
        balanceChange = try container.decodeAmount(forKey: .balanceChange)
        time = try container.decode(Int.self, forKey: .time)
        block = try container.decodeIfPresent(Int.self, forKey: .block)
        price = try container.decodeIfPresent(PriceModel.self, forKey: .price)
    }
}
