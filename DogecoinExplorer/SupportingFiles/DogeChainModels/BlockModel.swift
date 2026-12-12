//
//  BlockModel.swift
//  DogecoinExplorer
//
//  GET v3/block/{height|hash|latest} and v3/blocks/latest
//

import Foundation

/// Which block to load.
enum BlockID: Hashable, Sendable {
    case height(Int)
    /// 64 hex characters, lowercased.
    case hash(String)
    /// The newest block.
    case latest

    /// "6000000", a block hash or "latest"; nil for anything else.
    init?(_ text: String) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.lowercased() == "latest" {
            self = .latest
        } else if text.wholeMatch(of: /[0-9]{1,9}/) != nil, let height = Int(text) {
            self = .height(height)
        } else if text.wholeMatch(of: /[0-9a-fA-F]{64}/) != nil {
            self = .hash(text.lowercased())
        } else {
            return nil
        }
    }

    /// The last part of the API path.
    var pathComponent: String {
        switch self {
        case .height(let height): return "\(height)"
        case .hash(let hash): return hash
        case .latest: return "latest"
        }
    }
}

/// A block with its reward, fees and transaction ids.
struct BlockModel: Equatable, Sendable {
    let hash: String
    let height: Int
    /// Nil for the genesis block.
    let previousBlockHash: String?
    /// Nil for the newest block.
    let nextBlockHash: String?
    let isOrphan: Bool
    let difficulty: Decimal
    /// Unix seconds.
    let time: Int
    let confirmations: Int
    let merkleRoot: String
    let txCount: Int
    /// Transaction ids, the coinbase first.
    let txs: [String]
    let reward: Decimal
    let fees: Decimal
    let valueOut: Decimal
    let version: Int
    let nonce: Int
    let bits: String
    /// Bytes.
    let size: Int
    let weight: Int?
    /// The DOGE price when the block was mined; nil when unknown.
    let price: PriceModel?
}

/// A block as the list of newest blocks shows it.
struct BlockSummaryModel: Equatable, Sendable {
    let height: Int
    /// Unix seconds.
    let time: Int
    let txCount: Int
    /// Bytes.
    let size: Int
    let weight: Int?
    let version: Int
    /// The address paid for the block; look its pool name up with `loadLabels`.
    let miner: String?
    let difficulty: Decimal
    let rewardAndFees: Decimal
    let price: PriceModel?
}

extension BlockModel: Decodable {
    private enum CodingKeys: String, CodingKey {
        case hash, height, difficulty, time, confirmations, txs, reward, fees, version, nonce, bits, size, weight, price
        case previousBlockHash = "previous_block_hash", nextBlockHash = "next_block_hash", isOrphan = "is_orphan"
        case merkleRoot = "merkleroot", txCount = "num_txs", valueOut = "value_out"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        hash = try container.decode(String.self, forKey: .hash)
        height = try container.decode(Int.self, forKey: .height)
        previousBlockHash = try container.decodeIfPresent(String.self, forKey: .previousBlockHash)
        nextBlockHash = try container.decodeIfPresent(String.self, forKey: .nextBlockHash)
        isOrphan = try container.decode(Bool.self, forKey: .isOrphan)
        difficulty = try container.decodeNumber(forKey: .difficulty)
        time = try container.decode(Int.self, forKey: .time)
        confirmations = try container.decode(Int.self, forKey: .confirmations)
        merkleRoot = try container.decode(String.self, forKey: .merkleRoot)
        txCount = try container.decode(Int.self, forKey: .txCount)
        txs = try container.decode([String].self, forKey: .txs)
        reward = try container.decodeAmount(forKey: .reward)
        fees = try container.decodeAmount(forKey: .fees)
        valueOut = try container.decodeAmount(forKey: .valueOut)
        version = try container.decode(Int.self, forKey: .version)
        nonce = try container.decode(Int.self, forKey: .nonce)
        bits = try container.decode(String.self, forKey: .bits)
        size = try container.decode(Int.self, forKey: .size)
        weight = try container.decodeIfPresent(Int.self, forKey: .weight)
        price = try container.decodeIfPresent(PriceModel.self, forKey: .price)
    }
}

extension BlockSummaryModel: Decodable {
    private enum CodingKeys: String, CodingKey {
        case height, time, size, weight, version, miner, difficulty, price
        case txCount = "num_txs", rewardAndFees = "reward_and_fees"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        height = try container.decode(Int.self, forKey: .height)
        time = try container.decode(Int.self, forKey: .time)
        txCount = try container.decode(Int.self, forKey: .txCount)
        size = try container.decode(Int.self, forKey: .size)
        weight = try container.decodeIfPresent(Int.self, forKey: .weight)
        version = try container.decode(Int.self, forKey: .version)
        miner = try container.decodeIfPresent(String.self, forKey: .miner)
        difficulty = try container.decodeNumber(forKey: .difficulty)
        rewardAndFees = try container.decodeAmount(forKey: .rewardAndFees)
        price = try container.decodeIfPresent(PriceModel.self, forKey: .price)
    }
}

/// The `data` of v3/blocks/latest.
struct LatestBlocksModel: Decodable, Sendable {
    let blocks: [BlockSummaryModel]
}
