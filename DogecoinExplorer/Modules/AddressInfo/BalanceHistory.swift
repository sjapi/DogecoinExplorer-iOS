//
//  BalanceHistory.swift
//  DogecoinExplorer
//

import Foundation

/// The balance of an address over its loaded transactions, walked back from the balance now.
struct BalanceHistory: Equatable {
    /// What one transaction did to the balance.
    struct Change: Equatable {
        /// Nil while unconfirmed.
        let time: Int?
        /// Received minus sent.
        let amount: Decimal
    }

    struct Point: Equatable {
        let time: Int
        /// The balance from `time` on.
        let balance: Decimal
    }

    /// Oldest first: the balance before the oldest loaded transaction, after each transaction, and now.
    let points: [Point]
    /// The transactions the points come from.
    let loadedTransactions: Int
    let totalTransactions: Int
    /// Every transaction of the address is loaded: the history goes back to its start.
    let isComplete: Bool

    /// `changes`: newest first, as the list shows them.
    init(balance: Decimal, changes: [Change], totalTransactions: Int, isComplete: Bool, now: Int) {
        var points = [Point(time: now, balance: balance)]
        var running = balance
        for change in changes {
            points.append(Point(time: change.time ?? now, balance: running))
            running -= change.amount
        }
        if let oldest = changes.last {
            points.append(Point(time: (oldest.time ?? now) - 1, balance: running))
        }
        self.points = points.reversed()
        self.loadedTransactions = changes.count
        self.totalTransactions = totalTransactions
        self.isComplete = isComplete
    }

    /// A line needs a transaction to start from.
    var canBeDrawn: Bool { loadedTransactions > 0 }

    /// Says how far back the line goes.
    var caption: String {
        if isComplete {
            return "All \(NetworkFormat.integer(loadedTransactions)) transactions"
        }
        let loaded = NetworkFormat.integer(loadedTransactions)
        let total = NetworkFormat.integer(totalTransactions)
        let since = points.first.map { ($0.time + 1).formatUnixTime(style: .shorten) } ?? ""
        return "Only the last \(loaded) of \(total) transactions, since \(since). Load more to go further back"
    }
}
