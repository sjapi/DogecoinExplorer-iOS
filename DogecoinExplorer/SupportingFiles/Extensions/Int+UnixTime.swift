//
//  Int+UnixTime.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 18.04.2023.
//

import Foundation

extension Int {
    enum TimeStyle: String {
        case shorten = "d MMM yyyy"
        case detailed = "yyyy-MM-dd HH:mm:ss Z"
    }

    func formatUnixTime(style: TimeStyle, timeZone: TimeZone = .current) -> String {
        let date = Date(timeIntervalSince1970: Double(self))
        return UnixTimeFormatters.formatter(style: style, timeZone: timeZone).string(from: date)
    }
}

/// Date formatters are expensive to make: one per style and time zone, reused by every cell.
private enum UnixTimeFormatters {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var cache: [String: DateFormatter] = [:]  // guarded by lock

    static func formatter(style: Int.TimeStyle, timeZone: TimeZone) -> DateFormatter {
        lock.lock()
        defer { lock.unlock() }
        let key = "\(style.rawValue)|\(timeZone.identifier)"
        if let formatter = cache[key] {
            return formatter
        }
        let formatter = DateFormatter()
        // fixed formats: the same digits and month names whatever the user's language and calendar
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = timeZone
        formatter.dateFormat = style.rawValue
        cache[key] = formatter
        return formatter
    }
}
