//
//  PortfolioEntry.swift
//  DogecoinExplorer
//
//  Shared with the widget extension.
//

import Foundation
import WidgetKit

/// What the Portfolio widget shows at `date`.
struct PortfolioEntry: TimelineEntry, Equatable, Sendable {
    enum Content: Equatable, Sendable {
        /// No tracked addresses (or the app never shared them).
        case empty
        case loaded(Portfolio)
        /// No balance could be loaded.
        case failed
    }

    struct Portfolio: Equatable, Sendable {
        let totalDoge: Decimal
        /// Nil when the price is not known.
        let totalUSD: Decimal?
        /// The loaded addresses, the largest balance first.
        let rows: [Row]
        /// Addresses left out of the total because they did not load.
        let missing: Int

        /// "120,50 DOGE".
        var dogeText: String { "\(totalDoge)".formatNumberString() }
        /// "12,05 USD".
        var usdText: String? { totalUSD.map(FiatFormatter.usd) }

        var accessibilityLabel: String {
            ["Portfolio: \(dogeText)", usdText].compactMap { $0 }.joined(separator: ", ")
        }
    }

    struct Row: Equatable, Sendable, Identifiable {
        let address: String
        let name: String
        let balance: Decimal

        var id: String { address }
        /// The name given in the app, or the shortened address.
        var title: String { name.isEmpty ? address.shorten(prefix: 5, suffix: 5) : name }
        var balanceText: String { "\(balance)".formatNumberString() }
        var link: DeepLink { .address(address) }
    }

    let date: Date
    let content: Content

    /// For the widget gallery and the placeholder.
    static func sample(at date: Date) -> PortfolioEntry {
        PortfolioEntry(date: date, content: .loaded(Portfolio(
            totalDoge: Decimal(string: "152340.5")!, totalUSD: Decimal(string: "19743.33")!,
            rows: [
                Row(address: "DH5yaieqoZN36fDVciNyRueRGvGLR3mr7L", name: "Savings", balance: Decimal(string: "120000")!),
                Row(address: "D7JeqAsJ9Vie3VnpticCJ2N9s2RJQQjgiG", name: "Mining", balance: Decimal(string: "30140.5")!),
                Row(address: "DQL55LjFkYagcCdx9HXztYAepcXY3jb6Wa", name: "", balance: Decimal(string: "2200")!),
            ],
            missing: 0
        )))
    }
}
