//
//  DeepLink.swift
//  DogecoinExplorer
//
//  Shared with the widget extension.
//

import Foundation

/// Where a widget tap opens the app: `dogeexplorer://address/<address>`, `dogeexplorer://portfolio`, `dogeexplorer://price`.
enum DeepLink: Equatable, Sendable {
    /// The address screen.
    case address(String)
    /// The tracked addresses.
    case portfolio
    /// The network screen with the price.
    case price

    static let scheme = "dogeexplorer"

    /// Nil for any other link, and for an address whose checksum is wrong.
    init?(url: URL) {
        guard url.scheme?.lowercased() == Self.scheme, let host = url.host()?.lowercased() else { return nil }
        let path = url.pathComponents.filter { $0 != "/" }
        switch (host, path.count) {
        case ("portfolio", 0):
            self = .portfolio
        case ("price", 0):
            self = .price
        case ("address", 1) where DogecoinAddress.isValid(path[0]):
            self = .address(path[0])
        default:
            return nil
        }
    }

    var url: URL {
        switch self {
        case .address(let address): URL(string: "\(Self.scheme)://address/\(address)")!
        case .portfolio: URL(string: "\(Self.scheme)://portfolio")!
        case .price: URL(string: "\(Self.scheme)://price")!
        }
    }
}
