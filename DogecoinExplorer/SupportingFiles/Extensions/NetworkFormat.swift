//
//  NetworkFormat.swift
//  DogecoinExplorer
//
//  Numbers of the Network tab and the rich list, in the same format as the app's amounts:
//  spaces between thousands and a decimal comma, whatever the user's language.
//

import Foundation

enum NetworkFormat {
    /// "6 487 390": rounded to a whole number.
    static func integer(_ value: Int) -> String {
        formatter(fractionDigits: 0...0).string(for: value) ?? "\(value)"
    }

    static func integer(_ value: Decimal) -> String {
        formatter(fractionDigits: 0...0).string(for: value) ?? "\(value)"
    }

    /// Hashes a second in the largest unit that keeps the number at 1 or more: "2,19 PH/s".
    static func hashrate(_ hashesPerSecond: Decimal) -> String {
        let units = ["H/s", "kH/s", "MH/s", "GH/s", "TH/s", "PH/s", "EH/s"]
        var value = hashesPerSecond
        var unit = 0
        while value >= 1000, unit < units.count - 1 {
            value /= 1000
            unit += 1
        }
        return "\(number(value, fractionDigits: 2...2)) \(units[unit])"
    }

    /// Bytes in decimal units: "999 B", "44,2 kB", "1,3 MB".
    static func bytes(_ count: Int) -> String {
        let units = ["kB", "MB", "GB", "TB"]
        guard count >= 1000 else { return "\(integer(count)) B" }
        var value = Decimal(count) / 1000
        var unit = 0
        while value >= 1000, unit < units.count - 1 {
            value /= 1000
            unit += 1
        }
        return "\(number(value, fractionDigits: 1...1)) \(units[unit])"
    }

    /// A fraction as a percentage: 0.0335 is "3,35 %"; a tiny one keeps up to 4 decimals instead of "0,00 %".
    static func percent(_ fraction: Double) -> String {
        let percent = fraction * 100
        let digits = percent > 0 && percent < 0.01 ? 2...4 : 2...2
        return "\(number(Decimal(percent), fractionDigits: digits)) %"
    }

    /// A fee rate in DOGE a kilobyte, the way Dogecoin wallets show it: 31 343 koinu a byte is "0,3134 DOGE/kB".
    static func feeRate(koinuPerByte: Double) -> String {
        // koinu/B × 1000 B/kB ÷ 100 000 000 koinu/DOGE
        let dogePerKilobyte = Decimal(koinuPerByte) / 100_000
        return "\(number(dogePerKilobyte, fractionDigits: 2...4)) DOGE/kB"
    }

    /// A price in US dollars: "$0,0490" below a dollar, "$1 234,57" above.
    static func usd(_ price: Decimal) -> String {
        let digits = price < 1 ? 4...4 : 2...2
        return "$\(number(price, fractionDigits: digits))"
    }

    /// How long ago a block was mined: "45 s ago", "3 min ago", "2 h ago", "3 d ago".
    static func age(of unixTime: Int, now: Date) -> String {
        let seconds = Int(now.timeIntervalSince1970) - unixTime
        switch seconds {
        case ..<5: return "just now"
        case ..<60: return "\(seconds) s ago"
        case ..<3_600: return "\(seconds / 60) min ago"
        case ..<86_400: return "\(seconds / 3_600) h ago"
        default: return "\(seconds / 86_400) d ago"
        }
    }

    /// An amount with its sign: "+20 193 460,76 DOGE", "-5,00 DOGE", "0,00 DOGE".
    static func signedAmount(_ amount: Decimal) -> String {
        let text = "\(amount.magnitude)".formatNumberString()
        if amount > 0 { return "+\(text)" }
        if amount < 0 { return "-\(text)" }
        return text
    }
}

// MARK: - Private
private extension NetworkFormat {
    static let lock = NSLock()
    nonisolated(unsafe) static var cache: [ClosedRange<Int>: NumberFormatter] = [:]  // guarded by lock

    static func number(_ value: Decimal, fractionDigits: ClosedRange<Int>) -> String {
        formatter(fractionDigits: fractionDigits).string(for: value) ?? "\(value)"
    }

    /// The app's number format; one formatter per number of decimals, made once.
    static func formatter(fractionDigits: ClosedRange<Int>) -> NumberFormatter {
        lock.lock()
        defer { lock.unlock() }
        if let formatter = cache[fractionDigits] {
            return formatter
        }
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = true
        formatter.groupingSeparator = " "
        formatter.decimalSeparator = ","
        formatter.roundingMode = .halfUp
        formatter.minimumFractionDigits = fractionDigits.lowerBound
        formatter.maximumFractionDigits = fractionDigits.upperBound
        cache[fractionDigits] = formatter
        return formatter
    }
}
