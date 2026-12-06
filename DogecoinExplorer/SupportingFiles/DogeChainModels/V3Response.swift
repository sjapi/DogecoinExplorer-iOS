//
//  V3Response.swift
//  DogecoinExplorer
//
//  What every v3 answer of dogechain.com has in common.
//

import Foundation

/// Every v3 answer: `{"status": "success", "data": …}`.
struct V3Response<T: Decodable & Sendable>: Decodable, Sendable {
    let data: T
}

/// A refused v3 request: `{"status": "fail", "data": {"error_message": …}}`.
struct V3Failure: Decodable, Sendable {
    let status: String
    let data: Message

    struct Message: Decodable, Sendable {
        let errorMessage: String

        private enum CodingKeys: String, CodingKey {
            case errorMessage = "error_message"
        }
    }
}

/// The DOGE price in `currency` when a block or transaction was mined.
struct PriceModel: Equatable, Sendable {
    let value: Decimal
    let currency: String
}

extension PriceModel: Decodable {
    private enum CodingKeys: String, CodingKey {
        case value, currency
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        value = try container.decodeAmount(forKey: .value)
        currency = try container.decode(String.self, forKey: .currency)
    }
}

// MARK: - Amounts
extension KeyedDecodingContainer {
    /// An amount the API sends as a decimal string ("15.31194000"), exactly, never through Double.
    func decodeAmount(forKey key: Key) throws -> Decimal {
        let text = try decode(String.self, forKey: key)
        guard let amount = Decimal(exactly: text) else {
            throw DecodingError.dataCorruptedError(forKey: key, in: self, debugDescription: "not a decimal amount: \(text)")
        }
        return amount
    }

    /// The same, for an amount that may be null or missing.
    func decodeAmountIfPresent(forKey key: Key) throws -> Decimal? {
        guard try decodeNil(forKey: key) == false else { return nil }
        return try decodeAmount(forKey: key)
    }
}

extension KeyedDecodingContainer {
    /// A number the API sends either as a JSON number or as a decimal string, such as a hashrate.
    func decodeNumber(forKey key: Key) throws -> Decimal {
        if let text = try? decode(String.self, forKey: key) {
            guard let value = Decimal(exactly: text) else {
                throw DecodingError.dataCorruptedError(forKey: key, in: self, debugDescription: "not a number: \(text)")
            }
            return value
        }
        return try decode(Decimal.self, forKey: key)
    }
}

extension Decimal {
    /// Only a whole decimal string: `Decimal(string:)` alone takes "12abc" as 12.
    init?(exactly text: String) {
        guard text.wholeMatch(of: /-?[0-9]+(\.[0-9]+)?/) != nil,
              let value = Decimal(string: text, locale: Locale(identifier: "en_US_POSIX")) else { return nil }
        self = value
    }
}
