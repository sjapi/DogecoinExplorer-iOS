//
//  RichListModel.swift
//  DogecoinExplorer
//
//  GET v3/richlist?page=N
//

import Foundation

/// One page (100 rows) of the 1 000 addresses holding the most DOGE.
struct RichListModel: Equatable, Sendable {
    /// The height the balances were counted at.
    let height: Int
    /// Unix seconds of that block.
    let time: Int
    let supply: Decimal
    let page: Int
    let totalRows: Int
    let rows: [Row]

    struct Row: Equatable, Sendable {
        let rank: Int
        /// Nil for a non-standard script.
        let address: String?
        let balance: Decimal
        /// A fraction of the supply: 0.17 is 17 %.
        let shareOfSupply: Double
        let txCount: Int
        let received: Decimal
        let sent: Decimal
        let firstSeen: Seen?
        let lastSeen: Seen?
        /// The balance change over a day; nil until a day of snapshots exists.
        let delta24h: Decimal?
        let delta7d: Decimal?
        /// A known owner, such as an exchange or a pool.
        let label: String?
    }

    /// A block an address appeared in.
    struct Seen: Equatable, Sendable, Decodable {
        let height: Int
        /// Unix seconds.
        let time: Int
    }
}

extension RichListModel: Decodable {
    private enum CodingKeys: String, CodingKey {
        case height, time, supply, page, rows, totalRows = "total_rows"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        height = try container.decode(Int.self, forKey: .height)
        time = try container.decode(Int.self, forKey: .time)
        supply = try container.decodeAmount(forKey: .supply)
        page = try container.decode(Int.self, forKey: .page)
        totalRows = try container.decode(Int.self, forKey: .totalRows)
        rows = try container.decode([Row].self, forKey: .rows)
    }
}

extension RichListModel.Row: Decodable {
    private enum CodingKeys: String, CodingKey {
        case rank, address, balance, received, sent, label
        case shareOfSupply = "share_of_supply", txCount = "tx_count", firstSeen = "first_seen", lastSeen = "last_seen"
        case delta24h = "delta_24h", delta7d = "delta_7d"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        rank = try container.decode(Int.self, forKey: .rank)
        address = try container.decodeIfPresent(String.self, forKey: .address)
        balance = try container.decodeAmount(forKey: .balance)
        shareOfSupply = try container.decode(Double.self, forKey: .shareOfSupply)
        txCount = try container.decode(Int.self, forKey: .txCount)
        received = try container.decodeAmount(forKey: .received)
        sent = try container.decodeAmount(forKey: .sent)
        firstSeen = try container.decodeIfPresent(RichListModel.Seen.self, forKey: .firstSeen)
        lastSeen = try container.decodeIfPresent(RichListModel.Seen.self, forKey: .lastSeen)
        delta24h = try container.decodeAmountIfPresent(forKey: .delta24h)
        delta7d = try container.decodeAmountIfPresent(forKey: .delta7d)
        label = try container.decodeIfPresent(String.self, forKey: .label)
    }
}
