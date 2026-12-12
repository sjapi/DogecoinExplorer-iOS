//
//  PriceEntry.swift
//  DogecoinExplorer
//
//  Shared with the widget extension.
//

import Foundation
import WidgetKit

/// What the DOGE price widget shows at `date`.
struct PriceEntry: TimelineEntry, Equatable, Sendable {
    let date: Date
    /// One DOGE in US dollars; nil when nothing could be loaded.
    let priceUSD: Decimal?
    /// Against 24 hours ago, as a fraction: 0.05 is 5 % up.
    let change24h: Double?
    /// The hourly prices of the last 24 hours, oldest first.
    let points: [Double]

    /// "0,1311 USD", or a dash.
    var priceText: String {
        priceUSD.map(FiatFormatter.usd) ?? "—"
    }

    /// "+2,15 %" or "−2,15 %".
    var changeText: String? {
        change24h.map { "\($0 < 0 ? "−" : "+")\(NetworkFormat.percent(abs($0)))" }
    }

    var isUp: Bool {
        (change24h ?? 0) >= 0
    }

    var accessibilityLabel: String {
        guard priceUSD != nil else { return "DOGE price unavailable" }
        return ["DOGE price \(priceText)", changeText.map { "\($0) in 24 hours" }].compactMap { $0 }.joined(separator: ", ")
    }

    /// For the widget gallery and the placeholder.
    static func sample(at date: Date) -> PriceEntry {
        let points = (0...24).map { 0.12 + 0.006 * sin(Double($0) / 3) + 0.0004 * Double($0) }
        return PriceEntry(date: date, priceUSD: Decimal(string: "0.1296"), change24h: 0.0342, points: points)
    }
}
