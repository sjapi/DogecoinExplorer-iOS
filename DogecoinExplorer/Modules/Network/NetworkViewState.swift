//
//  NetworkViewState.swift
//  DogecoinExplorer
//

import Foundation

enum NetworkViewState {
    case initial

    /// The first load: nothing to show yet.
    case loading

    /// New numbers: redraw the cards and the blocks.
    case loaded

    /// Nothing could be loaded and there is nothing to show.
    case failed(message: String)

    /// A pull-to-refresh failed; the old numbers stay.
    case message(text: String)

    case endRefreshing

    /// `id`: the block height.
    case openBlock(id: String)

    case openRichList

    case openCharts
}

/// A card of title-value rows.
struct NetworkCard: Equatable {
    enum Style: Equatable {
        /// The accent card at the top, like the address card.
        case highlighted
        case plain
    }

    struct Row: Equatable {
        /// The screen a row opens when it is tapped.
        enum Link: Equatable {
            case charts
        }

        let title: String
        let value: String
        /// The value is a hash or an address.
        var isMonospaced = false
        /// Nil for a row that only informs.
        var link: Link?
    }

    let title: String
    let style: Style
    let rows: [Row]
}

/// One of the newest blocks, ready to show.
struct LatestBlockRow: Equatable {
    /// "6 487 390".
    let height: String
    /// "1 min ago".
    let age: String
    /// "6 txs · 2,6 kB".
    let details: String
    /// The pool name, or the shortened payout address; nil when unknown.
    let miner: String?
    let accessibilityLabel: String
    /// The miner is the shortened address: shown monospaced.
    var minerIsAddress = false
}
