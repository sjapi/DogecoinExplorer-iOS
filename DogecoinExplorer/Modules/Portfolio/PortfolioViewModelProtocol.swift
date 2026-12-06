//
//  PortfolioViewModelProtocol.swift
//  DogecoinExplorer
//

import Foundation

/// The total of the tracked addresses at the top of the main screen, and the balance of each row.
@MainActor
protocol PortfolioViewModel: AnyObject {
    var observableViewState: Observable<PortfolioViewState> { get }

    /// Loads the balances that are missing or old; call it whenever the list may have changed.
    func refresh()

    /// The balance of the tracked address in `row`, once loaded: "100,50 DOGE".
    func balance(at row: Int) -> String?
}
