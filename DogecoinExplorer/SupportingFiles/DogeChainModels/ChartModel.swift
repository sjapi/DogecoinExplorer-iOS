//
//  ChartModel.swift
//  DogecoinExplorer
//
//  GET v3/chart/{series}?interval=
//

import Foundation

/// The chart series the API has.
enum ChartSeries: String, CaseIterable, Sendable {
    case txCount = "tx_count"
    case blockSize = "block_size"
    case activeAddresses = "active_addresses"
    case newAddresses = "new_addresses"
    /// An object series: transfers by size bucket.
    case transfers
    /// An object series.
    case transfersSent = "transfers_sent"
    case feesMedian = "fees_median"
    case feesTotal = "fees_total"
    /// Hashes a second.
    case hashrate
    case difficulty
    case blockInterval = "block_interval"
    /// An object series: blocks by pool name.
    case poolShare = "pool_share"
    case lookalikes
    case lookalikeSenders = "lookalike_senders"
    case supply
    case priceUSD = "price_usd"
    /// An object series: the share of the top 10, 100 and 1 000 addresses.
    case holderShare = "holder_share"
    /// The only series with `.minute`.
    case txPerMinute = "tx_per_min"
}

/// The bucket size of a chart.
enum ChartInterval: String, CaseIterable, Sendable {
    case minute, hour, day, block, week, month
}

/// The points of a chart series, oldest first.
struct ChartModel: Equatable, Sendable, Decodable {
    let series: String
    let interval: String
    let points: [ChartPoint]
}

/// One bucket of a chart.
struct ChartPoint: Equatable, Sendable {
    /// Bucket start, unix seconds.
    let time: Int
    /// Number series only; often empty.
    let label: String?
    /// The value of a number series; nil when not yet known, and for object series.
    let value: Double?
    /// The value of an object series (transfers, transfers_sent, pool_share, holder_share).
    let breakdown: [String: JSONValue]?
}

extension ChartPoint: Decodable {
    private enum CodingKeys: String, CodingKey {
        case time = "t", label, value = "v"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        time = try container.decode(Int.self, forKey: .time)
        label = try container.decodeIfPresent(String.self, forKey: .label)
        switch try container.decodeIfPresent(JSONValue.self, forKey: .value) {
        case .number(let number)?:
            value = number
            breakdown = nil
        case .object(let object)?:
            value = nil
            breakdown = object
        default:
            value = nil
            breakdown = nil
        }
    }
}

/// Any JSON value, for the parts of an answer whose shape varies.
enum JSONValue: Equatable, Sendable {
    case string(String)
    case number(Double)
    case bool(Bool)
    case object([String: JSONValue])
    case array([JSONValue])
    case null

    /// A number, or a string holding one (amounts come as strings).
    var number: Double? {
        switch self {
        case .number(let number): return number
        case .string(let text): return Double(text)
        default: return nil
        }
    }

    /// A member of an object.
    subscript(key: String) -> JSONValue? {
        if case .object(let object) = self { return object[key] }
        return nil
    }
}

extension JSONValue: Decodable {
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let bool = try? container.decode(Bool.self) {
            self = .bool(bool)
        } else if let number = try? container.decode(Double.self) {
            self = .number(number)
        } else if let text = try? container.decode(String.self) {
            self = .string(text)
        } else if let array = try? container.decode([JSONValue].self) {
            self = .array(array)
        } else {
            self = .object(try container.decode([String: JSONValue].self))
        }
    }
}
