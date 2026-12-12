//
//  NetworkStatusModel.swift
//  DogecoinExplorer
//
//  GET v3/network
//

import Foundation

/// The chain tip, the hashrate, the mempool and the DOGE price.
struct NetworkStatusModel: Equatable, Sendable {
    let network: String
    /// Height of the newest block.
    let blockCount: Int
    let bestBlockHash: String
    /// Hashes a second.
    let hashrate: Decimal
    let mempool: MempoolModel
    let priceUSD: Decimal?
}

/// Transactions waiting to be mined, and the blocks they would fill.
struct MempoolModel: Equatable, Sendable {
    let txs: Int
    let bytes: Int
    /// Unix seconds.
    let updatedAt: Int
    /// The next blocks as they would be mined now, the next one first.
    let blocks: [FeeProjectionModel]
}

/// One projected upcoming block. Fee rates in koinu per byte (1 DOGE = 100 000 000 koinu).
struct FeeProjectionModel: Equatable, Sendable {
    /// 1 for the next block.
    let blockNumber: Int
    let txs: Int
    let bytes: Int
    let minFeeRate: Double
    let medianFeeRate: Double
    let maxFeeRate: Double
}

extension NetworkStatusModel: Decodable {
    private enum CodingKeys: String, CodingKey {
        case network, info
        case priceUSD = "price_usd"
    }

    private enum InfoKeys: String, CodingKey {
        case blockCount = "block_count", bestBlockHash = "best_block_hash", hashrate, mempool
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        network = try container.decode(String.self, forKey: .network)
        priceUSD = try container.decodeIfPresent(Decimal.self, forKey: .priceUSD)
        let info = try container.nestedContainer(keyedBy: InfoKeys.self, forKey: .info)
        blockCount = try info.decode(Int.self, forKey: .blockCount)
        bestBlockHash = try info.decode(String.self, forKey: .bestBlockHash)
        hashrate = try info.decodeNumber(forKey: .hashrate)
        mempool = try info.decode(MempoolModel.self, forKey: .mempool)
    }
}

extension MempoolModel: Decodable {
    private enum CodingKeys: String, CodingKey {
        case txs = "mempool_txs", bytes = "mempool_size", updatedAt = "updated_at", blocks
    }
}

extension FeeProjectionModel: Decodable {
    private enum CodingKeys: String, CodingKey {
        case blockNumber = "block_num", txs = "num_txs", bytes = "size"
        case minFeeRate = "min_fee_rate", medianFeeRate = "median_fee_rate", maxFeeRate = "max_fee_rate"
    }
}
