//
//  WidgetEntryBuilder.swift
//  DogecoinExplorer
//
//  Shared with the widget extension.
//

import Foundation

/// Builds the widget entries from the app's network layer.
struct WidgetEntryBuilder: Sendable {
    private static let day = 86_400
    /// The hourly series may miss an hour: a span this long still counts as 24 hours.
    private static let minimumChangeSpan = 23 * 3_600

    let networkManager: NetworkManager

    /// The price from v3/network (the newest chart point when it has none) and the last day of the hourly chart.
    func priceEntry(at date: Date) async -> PriceEntry {
        async let status = try? networkManager.loadNetworkStatus()
        async let chart = try? networkManager.loadChart(.priceUSD, interval: .hour)

        let known = (await chart)?.points.compactMap { point in point.value.map { (time: point.time, value: $0) } } ?? []
        let lastDay = known.last.map { last in known.filter { $0.time >= last.time - Self.day } } ?? []
        let price = (await status)?.priceUSD ?? lastDay.last.flatMap { Decimal(string: "\($0.value)") }

        var change: Double?
        if let price, let first = lastDay.first, let last = lastDay.last,
           last.time - first.time >= Self.minimumChangeSpan, first.value > 0 {
            change = NSDecimalNumber(decimal: price).doubleValue / first.value - 1
        }
        return PriceEntry(date: date, priceUSD: price, change24h: change, points: lastDay.map(\.value))
    }

    /// The balances of the shared addresses, totalled in DOGE and in USD at the v3/network price.
    func portfolioEntry(snapshot: WidgetSnapshot?, at date: Date) async -> PortfolioEntry {
        let addresses = snapshot?.addresses.sorted { $0.order < $1.order } ?? []
        guard !addresses.isEmpty else { return PortfolioEntry(date: date, content: .empty) }

        async let status = try? networkManager.loadNetworkStatus()
        let balances = await AddressBalances.load(of: addresses.map(\.address), networkManager: networkManager)
        let price = (await status)?.priceUSD

        // a stable sort: equal balances keep the app's order
        let rows = addresses
            .compactMap { tracked in balances[tracked.address].map { PortfolioEntry.Row(address: tracked.address, name: tracked.name, balance: $0) } }
            .enumerated().sorted { $0.element.balance != $1.element.balance ? $0.element.balance > $1.element.balance : $0.offset < $1.offset }
            .map(\.element)
        guard !rows.isEmpty else { return PortfolioEntry(date: date, content: .failed) }

        let total = rows.map(\.balance).reduce(0, +)
        return PortfolioEntry(date: date, content: .loaded(.init(
            totalDoge: total, totalUSD: price.map { total * $0 }, rows: rows, missing: addresses.count - rows.count
        )))
    }
}
