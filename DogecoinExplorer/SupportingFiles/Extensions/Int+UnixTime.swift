//
//  Int+UnixTime.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 18.04.2023.
//

import Foundation

extension Int {
    enum TimeStyle {
        case shorten
        case detailed
    }
    
    func formatUnixTime(style: TimeStyle, timeZone: TimeZone = .current) -> String {
        let date = Date(timeIntervalSince1970: Double(self))
        let dateFormatter = DateFormatter()
        // fixed formats: the same digits and month names whatever the user's language and calendar
        dateFormatter.locale = Locale(identifier: "en_US_POSIX")
        dateFormatter.calendar = Calendar(identifier: .gregorian)
        dateFormatter.timeZone = timeZone
        switch style {
        case .shorten:
            dateFormatter.dateFormat = "d MMM yyyy"
        case .detailed:
            dateFormatter.dateFormat = "yyyy-MM-dd HH:mm:ss Z"
        }
        return dateFormatter.string(from: date)
    }
}
