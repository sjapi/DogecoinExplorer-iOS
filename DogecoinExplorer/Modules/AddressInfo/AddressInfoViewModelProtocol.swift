//
//  AddressInfoViewProtocol.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 21.07.2023.
//

import Foundation

@MainActor
protocol AddressInfoViewModel {
    var observableViewState: Observable<AddressInfoViewState> { get }
    
    func viewDidLoad()
    
    var address: String { get }
    
    var formattedBalance: String { get }
    
    /// What the balance is worth in dollars, once the price is known: "≈ 3 086,88 USD".
    var formattedBalanceUSD: String? { get }
    
    /// The balance over the loaded transactions, for the chart.
    var balanceHistory: BalanceHistory { get }
    
    var totalTransactionsCount: String { get }
    
    var isTracked: Bool { get }
    
    func startTracking(name: String?)
    
    func rename(newName: String?)
    
    func deleteTracking()
    
    var numberOfLoadedTransactions: Int { get }
    
    func getViewModelForTransaction(at indexPath: IndexPath) -> TransactionCellViewModel
    
    func loadMoreTransactions()
    
    var allTransactionsLoaded: Bool { get }
    
    /// Reloads the balance and the first page; ends with `.refreshed` or a message, then `.endRefreshing`.
    func refresh()
    
    func didSelectTransaction(at indexPath: IndexPath)

    /// Which loaded transactions the list shows; "Load more" still pages through all of them.
    var selectedFilter: TransactionFilter { get }

    func selectFilter(_ filter: TransactionFilter)

    /// "Transactions", or why the list is empty.
    var transactionsTitle: String { get }
}

extension AddressInfoViewModel {
    var selectedFilter: TransactionFilter { .all }

    func selectFilter(_ filter: TransactionFilter) {}

    var transactionsTitle: String {
        numberOfLoadedTransactions == 0 ? TransactionFilter.all.emptyTitle : "Transactions"
    }

    var formattedBalanceUSD: String? { nil }

    var balanceHistory: BalanceHistory {
        BalanceHistory(balance: 0, changes: [], totalTransactions: 0, isComplete: true, now: 0)
    }
}
