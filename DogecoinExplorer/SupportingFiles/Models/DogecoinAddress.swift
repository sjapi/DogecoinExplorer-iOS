//
//  DogecoinAddress.swift
//  DogecoinExplorer
//

import CryptoKit
import Foundation

/// Checks a Dogecoin mainnet address before it is sent to the API.
enum DogecoinAddress {
    private static let alphabet = Array("123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz")
    private static let digits: [Character: Int] = Dictionary(uniqueKeysWithValues: alphabet.enumerated().map { ($1, $0) })

    /// 34 Base58 characters starting with D (pay to public key hash) or A / 9 (pay to script hash),
    /// whose Base58Check checksum is right: a mistyped character is caught here.
    static func isValid(_ address: String) -> Bool {
        guard address.count == 34, let first = address.first, "DA9".contains(first),
              let bytes = decodeBase58(address), bytes.count == 25 else {
            return false
        }
        let payload = bytes.prefix(21)
        let checksum = Data(SHA256.hash(data: Data(SHA256.hash(data: payload)))).prefix(4)
        return checksum.elementsEqual(bytes.suffix(4))
    }

    private static func decodeBase58(_ string: String) -> [UInt8]? {
        var bytes: [UInt8] = []  // little-endian
        for character in string {
            guard var carry = digits[character] else { return nil }
            for index in bytes.indices {
                carry += Int(bytes[index]) * 58
                bytes[index] = UInt8(carry & 0xff)
                carry >>= 8
            }
            while carry > 0 {
                bytes.append(UInt8(carry & 0xff))
                carry >>= 8
            }
        }
        let leadingZeros = string.prefix { $0 == "1" }.count
        return Array(repeating: 0, count: leadingZeros) + bytes.reversed()
    }
}
