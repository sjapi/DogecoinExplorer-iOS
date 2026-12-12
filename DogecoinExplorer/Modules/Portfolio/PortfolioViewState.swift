//
//  PortfolioViewState.swift
//  DogecoinExplorer
//

import Foundation

/// The total of the tracked addresses, formatted for the screen.
struct Portfolio: Equatable {
    /// "120,50 DOGE".
    let doge: String
    /// "12,05 USD"; nil when the price is not known.
    let usd: String?
    /// Says which addresses the total leaves out.
    let note: String?

    var accessibilityLabel: String {
        (["Portfolio: \(doge)", usd, note].compactMap { $0 }).joined(separator: ", ")
    }
}

enum PortfolioViewState: Equatable {
    /// No tracked addresses.
    case hidden

    case loading

    case loaded(Portfolio)

    /// No balance could be loaded.
    case failed
}
