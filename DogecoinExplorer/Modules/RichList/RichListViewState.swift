//
//  RichListViewState.swift
//  DogecoinExplorer
//

import Foundation

enum RichListViewState {
    case initial

    /// The first page: nothing to show yet.
    case loading

    /// The first page is in: show the rows.
    case loaded

    /// The first page could not be loaded.
    case failed(message: String)

    case startLoadMore

    /// More rows were added, or not, after a `.message`.
    case finishLoadMore

    /// The last page is in: no more "Load more".
    case allRowsLoaded

    case message(text: String)

    /// An address is loading.
    case startLoader

    case finishLoader

    case push(model: AddressInfoModel)
}

/// One of the richest addresses, ready to show.
struct RichListRow: Equatable {
    /// "#1".
    let rank: String
    /// The known owner, or the shortened address.
    let name: String
    /// "27 164 003 668,40 DOGE".
    let balance: String
    /// "17,30 %" of the supply.
    let share: String
    let accessibilityLabel: String
    /// False for a non-standard script, which has no address to open.
    let isSelectable: Bool
    /// The name is the shortened address: shown monospaced.
    var nameIsAddress = false
}
