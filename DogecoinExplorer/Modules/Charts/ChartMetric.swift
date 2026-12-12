//
//  ChartMetric.swift
//  DogecoinExplorer
//

import Foundation

/// What the Charts screen can draw.
enum ChartMetric: CaseIterable, Sendable {
    case price, hashrate, difficulty, transactions, medianFee

    var title: String {
        switch self {
        case .price: return "DOGE price"
        case .hashrate: return "Hashrate"
        case .difficulty: return "Difficulty"
        case .transactions: return "Transactions"
        case .medianFee: return "Median fee"
        }
    }

    var series: ChartSeries {
        switch self {
        case .price: return .priceUSD
        case .hashrate: return .hashrate
        case .difficulty: return .difficulty
        case .transactions: return .txCount
        case .medianFee: return .feesMedian
        }
    }

    /// A count per bucket: the bucket still running has only part of it.
    var isCount: Bool { self == .transactions }

    /// A value as the app writes amounts: "0,049 USD", "3,35 PH/s", "27 478 920", "0,4128 DOGE".
    func format(_ value: Double) -> String {
        switch self {
        case .price:
            return FiatFormatter.usd(Decimal(value))
        case .hashrate:
            var scaled = value
            var units = ["H/s", "kH/s", "MH/s", "GH/s", "TH/s", "PH/s", "EH/s"][...]
            while scaled >= 1_000, units.count > 1 {
                scaled /= 1_000
                units = units.dropFirst()
            }
            return "\(Self.decimals.string(from: NSNumber(value: scaled)) ?? "\(scaled)") \(units.first!)"
        case .difficulty, .transactions:
            return Self.whole.string(from: NSNumber(value: value.rounded())) ?? "\(value)"
        case .medianFee:
            return "\(Self.fee.string(from: NSNumber(value: value)) ?? "\(value)") DOGE"
        }
    }

    private static let decimals = makeFormatter(fractionDigits: 2...2)
    private static let whole = makeFormatter(fractionDigits: 0...0)
    private static let fee = makeFormatter(fractionDigits: 2...4)

    private static func makeFormatter(fractionDigits: ClosedRange<Int>) -> NumberFormatter {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = true
        formatter.groupingSeparator = " "
        formatter.decimalSeparator = ","
        formatter.minimumFractionDigits = fractionDigits.lowerBound
        formatter.maximumFractionDigits = fractionDigits.upperBound
        formatter.roundingMode = .halfUp
        return formatter
    }
}

/// How far back the Charts screen looks, and in which buckets.
enum ChartRange: CaseIterable, Sendable {
    case day, week, month, year, all

    var title: String {
        switch self {
        case .day: return "1D"
        case .week: return "1W"
        case .month: return "1M"
        case .year: return "1Y"
        case .all: return "All"
        }
    }

    /// For VoiceOver.
    var spokenTitle: String {
        switch self {
        case .day: return "1 day"
        case .week: return "1 week"
        case .month: return "1 month"
        case .year: return "1 year"
        case .all: return "All time"
        }
    }

    /// The API keeps 90 days of hours, 52 weeks and every month.
    var interval: ChartInterval {
        switch self {
        case .day, .week, .month: return .hour
        case .year: return .week
        case .all: return .month
        }
    }

    /// The span kept from the newest point back; nil for the whole series.
    var window: TimeInterval? {
        switch self {
        case .day: return 86_400
        case .week: return 7 * 86_400
        case .month: return 30 * 86_400
        case .year, .all: return nil
        }
    }

    /// The end of the bucket starting at `time`.
    func bucketEnd(after time: Int) -> Int {
        switch interval {
        case .week: return time + 7 * 86_400
        case .month:
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(identifier: "UTC")!
            let start = Date(timeIntervalSince1970: TimeInterval(time))
            return Int((calendar.date(byAdding: .month, value: 1, to: start) ?? start).timeIntervalSince1970)
        default: return time + 3_600
        }
    }

    /// Hours in local time; weeks and months are UTC buckets, shown as such so the day does not shift.
    func dateText(for time: Int, timeZone: TimeZone = .current) -> String {
        let formatter: DateFormatter
        switch self {
        case .day, .week, .month:
            formatter = Self.formatter("d MMM yyyy, HH:mm", timeZone: timeZone)
        case .year:
            formatter = Self.formatter("'Week of' d MMM yyyy", timeZone: TimeZone(identifier: "UTC")!)
        case .all:
            formatter = Self.formatter("MMM yyyy", timeZone: TimeZone(identifier: "UTC")!)
        }
        return formatter.string(from: Date(timeIntervalSince1970: TimeInterval(time)))
    }

    /// What one point stands for: "Hourly values over the last week".
    func footnote(firstPoint: Int) -> String {
        switch self {
        case .day: return "Hourly values over the last day"
        case .week: return "Hourly values over the last week"
        case .month: return "Hourly values over the last month"
        case .year: return "Weekly values over the last year"
        case .all:
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(identifier: "UTC")!
            let year = calendar.component(.year, from: Date(timeIntervalSince1970: TimeInterval(firstPoint)))
            return "Monthly values since \(year)"
        }
    }

    private static func formatter(_ format: String, timeZone: TimeZone) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = format
        formatter.timeZone = timeZone
        return formatter
    }
}
