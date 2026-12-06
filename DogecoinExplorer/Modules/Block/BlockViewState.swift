//
//  BlockViewState.swift
//  DogecoinExplorer
//

import Foundation

enum BlockViewState {
    case initial

    /// Nothing to show yet.
    case loading

    /// Redraw the cards and the transactions: the block, or its miner, came in.
    case loaded

    /// The block could not be loaded; the screen offers to try again.
    case failed(message: String)

    /// More rows at the end of the transactions.
    case transactionsAppended

    case message(text: String)

    /// Loading a tapped transaction.
    case startLoader

    case finishLoader

    case openTransaction(model: TransactionInfoModel)

    /// `id`: the neighbouring block's hash.
    case openBlock(id: String)
}

/// One transaction of the block.
struct BlockTransactionRow: Equatable {
    /// The transaction id, shortened.
    let title: String
    /// "Coinbase" for the first one, which pays the miner.
    let subtitle: String?
    let accessibilityLabel: String
}
