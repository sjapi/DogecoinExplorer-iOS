//
//  TransactionInfoViewModelImpl+Price.swift
//  DogecoinExplorer
//

import Foundation

extension TransactionInfoViewModelImpl {
    /// "\n≈ 0,85 USD at the time" for a DOGE amount, when the API knows the price at the transaction's time.
    func usdLine(for amount: String?) -> String {
        guard let price = transactionPriceUSD,
              let amount, let doge = Decimal(string: amount, locale: Locale(identifier: "en_US_POSIX")) else { return "" }
        return "\n≈ \(FiatFormatter.usd(doge: doge, price: price)) at the time"
    }
}
