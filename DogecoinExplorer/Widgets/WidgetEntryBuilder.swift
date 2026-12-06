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
}
