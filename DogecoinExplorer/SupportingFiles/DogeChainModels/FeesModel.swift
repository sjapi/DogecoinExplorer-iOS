//
//  FeesModel.swift
//  DogecoinExplorer
//
//  GET v3/fees
//

import Foundation

/// What it costs to send DOGE now. Fee rates in koinu per byte (1 DOGE = 100 000 000 koinu).
struct FeesModel: Equatable, Sendable {
    /// Rates of the transactions waiting in the mempool.
    let feeRate: FeeRange
    /// The lowest rate any pool has lately mined at, never below the 100 koinu/byte relay floor.
    let leastFeeRate: Double
    let suggestedFeeRate: Double
    /// Why the suggestion is what it is, in plain English.
    let suggestedFeeBasis: String
    /// The fee of a typical one-input, two-output payment.
    let simplePayment: SimplePayment
    let medianFeePaid: Decimal?
    /// How many recent blocks `medianFeePaid` covers.
    let medianFeePaidBlocks: Int
    let mempool: Mempool
    let priceUSD: Decimal?

    struct FeeRange: Equatable, Sendable, Decodable {
        let min: Double
        let median: Double
        let max: Double
    }

    struct SimplePayment: Equatable, Sendable {
        let bytes: Int
        let minFee: Decimal
        let suggestedFee: Decimal
    }

    struct Mempool: Equatable, Sendable {
        let bytes: Int
        let nextBlockTxs: Int
        let txs: Int
    }
}

extension FeesModel: Decodable {
    private enum CodingKeys: String, CodingKey {
        case feeRate = "fee_rate_koinu_per_byte", leastFeeRate = "least_fee_rate_koinu_per_byte"
        case suggestedFeeRate = "suggested_fee_rate_koinu_per_byte", suggestedFeeBasis = "suggested_fee_basis"
        case simplePayment = "simple_payment", medianFeePaid = "median_fee_paid"
        case medianFeePaidBlocks = "median_fee_paid_blocks", mempool, priceUSD = "price_usd"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        feeRate = try container.decode(FeeRange.self, forKey: .feeRate)
        leastFeeRate = try container.decode(Double.self, forKey: .leastFeeRate)
        suggestedFeeRate = try container.decode(Double.self, forKey: .suggestedFeeRate)
        suggestedFeeBasis = try container.decode(String.self, forKey: .suggestedFeeBasis)
        simplePayment = try container.decode(SimplePayment.self, forKey: .simplePayment)
        medianFeePaid = try container.decodeAmountIfPresent(forKey: .medianFeePaid)
        medianFeePaidBlocks = try container.decode(Int.self, forKey: .medianFeePaidBlocks)
        mempool = try container.decode(Mempool.self, forKey: .mempool)
        priceUSD = try container.decodeIfPresent(Decimal.self, forKey: .priceUSD)
    }
}

extension FeesModel.SimplePayment: Decodable {
    private enum CodingKeys: String, CodingKey {
        case bytes, minFee = "min_fee", suggestedFee = "suggested_fee"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        bytes = try container.decode(Int.self, forKey: .bytes)
        minFee = try container.decodeAmount(forKey: .minFee)
        suggestedFee = try container.decodeAmount(forKey: .suggestedFee)
    }
}

extension FeesModel.Mempool: Decodable {
    private enum CodingKeys: String, CodingKey {
        case bytes, nextBlockTxs = "next_block_txs", txs
    }
}
