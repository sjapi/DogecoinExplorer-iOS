//
//  DogecoinURI.swift
//  DogecoinExplorer
//

import Foundation

/// Reads the address out of a scanned QR code.
enum DogecoinURI {
    private static let scheme = "dogecoin:"

    /// A plain address or a `dogecoin:` URI (BIP 21 style, its `?amount=…` and other parameters dropped);
    /// nil for anything that is not a valid Dogecoin address.
    static func address(from code: String) -> String? {
        var text = Substring(code.trimmingCharacters(in: .whitespacesAndNewlines))
        if text.lowercased().hasPrefix(scheme) {
            text = text.dropFirst(scheme.count)
            if text.hasPrefix("//") {
                text = text.dropFirst(2)
            }
            text = text.prefix { $0 != "?" }
        }
        let address = String(text)
        return DogecoinAddress.isValid(address) ? address : nil
    }
}
