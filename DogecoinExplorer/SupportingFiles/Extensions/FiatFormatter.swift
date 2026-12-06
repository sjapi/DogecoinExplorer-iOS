//
//  FiatFormatter.swift
//  DogecoinExplorer
//

import Foundation

/// US dollars in the app's amount format: "3 087,12 USD", like "62 235,38 DOGE".
enum FiatFormatter {
    /// From 1 USD up: cents.
    private static let formatter = makeFormatter(maximumFractionDigits: 2)
    /// Below 1 USD, such as the price of one DOGE: "0,0496 USD", not "0,05 USD".
    private static let smallFormatter = makeFormatter(maximumFractionDigits: 4)

    private static func makeFormatter(maximumFractionDigits: Int) -> NumberFormatter {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = true
        formatter.groupingSeparator = " "
        formatter.decimalSeparator = ","
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = maximumFractionDigits
        formatter.roundingMode = .halfUp
        return formatter
    }

    static func usd(_ value: Decimal) -> String {
        let formatter = abs(value) < 1 ? smallFormatter : formatter
        let number = formatter.string(from: value as NSDecimalNumber) ?? "\(value)"
        return "\(number) USD"
    }

    /// What `amount` DOGE is worth at `price` USD a DOGE.
    static func usd(doge amount: Decimal, price: Decimal) -> String {
        usd(amount * price)
    }
}
