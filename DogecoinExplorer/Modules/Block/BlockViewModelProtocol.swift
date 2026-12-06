//
//  BlockViewModelProtocol.swift
//  DogecoinExplorer
//

import Foundation

/// One block, opened by height or hash: its numbers, its miner and its transactions.
@MainActor
protocol BlockViewModel {
    var observableViewState: Observable<BlockViewState> { get }

    /// The height or hash the screen was opened with.
    var blockID: String { get }

    /// "Block 6 000 000" once loaded.
    var title: String { get }

    /// The summary card first, then amounts and details.
    var cards: [NetworkCard] { get }

    /// "Transactions (2 749)".
    var transactionsTitle: String { get }

    /// The transactions shown so far, the coinbase first.
    var transactions: [BlockTransactionRow] { get }

    var hasMoreTransactions: Bool { get }

    var hasPreviousBlock: Bool { get }

    var hasNextBlock: Bool { get }

    /// `.loading`, then `.loaded` or `.failed`; a block found by search is `.loaded` at once.
    func viewDidLoad()

    func retry()

    /// Shows the next page of transactions: `.transactionsAppended`.
    func loadMoreTransactions()

    func didSelectTransaction(at index: Int)

    func didTapPreviousBlock()

    func didTapNextBlock()
}
