//
//  String+Ext.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 15.04.2023.
//

import UIKit

extension String {
    func shorten(prefix: Int, suffix: Int) -> String {
        return "\(self.prefix(prefix))...\(self.suffix(suffix))"
    }
    
    /// The app's amount format, the same for every user: "105 730 562,12 DOGE".
    private static let amountFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = true
        formatter.groupingSeparator = " "
        formatter.decimalSeparator = ","
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        return formatter
    }()
    
    func formatNumberString() -> String {
        guard let number = Decimal(string: self, locale: Locale(identifier: "en_US_POSIX")) else { return self }
        if let result = Self.amountFormatter.string(for: number) {
            return "\(result) DOGE"
        } else {
            return self
        }
    }
    
    func getRange(of substring: String) -> NSRange {
        return (self as NSString).range(of: substring)
    }
    
    func getUnderlinedString() -> NSAttributedString {
        let attributedString = NSMutableAttributedString.init(string: self)
        attributedString.addAttribute(
            NSAttributedString.Key.underlineStyle,
            value: 1,
            range: NSRange(
                location: 0,
                length: attributedString.length
            )
        )
        
        return attributedString
    }
}
