//
//  String+Ext.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 15.04.2023.
//

import UIKit

extension String {
    /// An address in a list or a card: "DH5yai…R3mr7L". Whole only where it is the subject of the screen.
    var shortAddress: String {
        shortened(edge: 6)
    }
    
    /// A transaction id or a block hash in a list or a card: "ca469638…9c2a2bbd".
    var shortHash: String {
        shortened(edge: 8)
    }
    
    /// The first and the last `edge` characters around an ellipsis; a text too short to gain from it stays whole.
    private func shortened(edge: Int) -> String {
        count > edge * 2 + 1 ? "\(prefix(edge))…\(suffix(edge))" : self
    }
    
    /// The app's amount format, the same for every user: "105 730 562,12 DOGE".
    private static let amountFormatter = makeAmountFormatter(maximumFractionDigits: 2)
    /// Below 1 DOGE, up to the 8 decimals of a koinu: a fee is "0,00226 DOGE", not "0,00 DOGE".
    private static let smallAmountFormatter = makeAmountFormatter(maximumFractionDigits: 8)
    /// A whole amount of a million or more has no ",00": "5 256 000 000 DOGE".
    private static let wholeAmountFormatter = makeAmountFormatter(minimumFractionDigits: 0, maximumFractionDigits: 0)
    private static let wholeAmountThreshold: Decimal = 1_000_000
    
    private static func makeAmountFormatter(minimumFractionDigits: Int = 2, maximumFractionDigits: Int) -> NumberFormatter {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = true
        formatter.groupingSeparator = " "
        formatter.decimalSeparator = ","
        formatter.minimumFractionDigits = minimumFractionDigits
        formatter.maximumFractionDigits = maximumFractionDigits
        return formatter
    }
    
    func formatNumberString() -> String {
        guard let number = Decimal(string: self, locale: Locale(identifier: "en_US_POSIX")) else { return self }
        let formatter: NumberFormatter
        if abs(number) < 1 {
            formatter = Self.smallAmountFormatter
        } else if abs(number) >= Self.wholeAmountThreshold, number == number.wholePart {
            formatter = Self.wholeAmountFormatter
        } else {
            formatter = Self.amountFormatter
        }
        if let result = formatter.string(for: number) {
            return "\(result) DOGE"
        } else {
            return self
        }
    }
    
    func getRange(of substring: String) -> NSRange {
        return (self as NSString).range(of: substring)
    }
}

private extension Decimal {
    /// Without what is after the decimal point.
    var wholePart: Decimal {
        var value = self
        var result = Decimal()
        NSDecimalRound(&result, &value, 0, sign == .minus ? .up : .down)
        return result
    }
}
