//
//  R.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 14.04.2023.
//

import UIKit

enum R {
    enum Colors {
        static let background:        UIColor = .RGB(r: 0,   g: 0,   b: 0)
        static let elementBackground: UIColor = .RGB(r: 31,  g: 33,  b: 37)
        static let lightGray:         UIColor = .RGB(r: 171, g: 171, b: 171)
        static let accent:            UIColor = .RGB(r: 254, g: 243, b: 195)

        /// Amounts coming in to an address.
        static let received: UIColor = accent
        /// Amounts going out of an address.
        static let sent: UIColor = .white
    }

    enum Layout {
        /// Cards, cells, buttons, the search bar and toasts.
        static let cornerRadius: CGFloat = 20
    }

    enum Spacing {
        /// Between neighbouring elements, and from the screen edges.
        static let small: CGFloat = 10
        /// Inside cards and cells.
        static let medium: CGFloat = 20
    }
}
