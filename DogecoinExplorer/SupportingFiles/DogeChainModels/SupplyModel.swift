//
//  SupplyModel.swift
//  DogecoinExplorer
//
//  GET v3/supply
//

import Foundation

/// How many DOGE exist, and how fast new ones are mined.
struct SupplyModel: Equatable, Sendable {
    let supply: Decimal
    /// The height the supply was counted at.
    let height: Int
    let perBlock: Decimal
    /// At the 60-second target: 525 960 blocks a year.
    let perYear: Decimal
    /// A fraction: 0.0337 is 3.37 %.
    let inflationNext12Months: Double
    /// The same at the past year's real pace; nil until the indexer has a year of blocks.
    let recentPace: RecentPace?

    struct RecentPace: Equatable, Sendable {
        let blockSeconds: Double
        let perYear: Decimal
        let inflationNext12Months: Double
    }
}

extension SupplyModel: Decodable {
    private enum CodingKeys: String, CodingKey {
        case supply, height, perBlock = "per_block", perYear = "per_year"
        case inflationNext12Months = "inflation_next_12_months", recentPace = "recent_pace"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        supply = try container.decodeAmount(forKey: .supply)
        height = try container.decode(Int.self, forKey: .height)
        perBlock = try container.decodeAmount(forKey: .perBlock)
        perYear = try container.decodeAmount(forKey: .perYear)
        inflationNext12Months = try container.decode(Double.self, forKey: .inflationNext12Months)
        recentPace = try container.decodeIfPresent(RecentPace.self, forKey: .recentPace)
    }
}

extension SupplyModel.RecentPace: Decodable {
    private enum CodingKeys: String, CodingKey {
        case blockSeconds = "block_seconds", perYear = "per_year", inflationNext12Months = "inflation_next_12_months"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        blockSeconds = try container.decode(Double.self, forKey: .blockSeconds)
        perYear = try container.decodeAmount(forKey: .perYear)
        inflationNext12Months = try container.decode(Double.self, forKey: .inflationNext12Months)
    }
}
