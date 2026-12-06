//
//  UIFont+DogeSans.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 16.05.2023.
//

import UIKit

extension UIFont {
    /// For hashes and addresses, where 0 and O, 1 and l must differ. Follows Dynamic Type like `dogeSans`,
    /// a little smaller: its letters are wider.
    static func monospaced(style: UIFont.TextStyle) -> UIFont {
        let fontSize: CGFloat
        switch style {
        case .largeTitle:
            fontSize = 22
        case .headline:
            fontSize = 17
        case .footnote:
            fontSize = 13
        default:
            fontSize = 15
        }
        let font = UIFont.monospacedSystemFont(ofSize: fontSize, weight: .regular)
        return UIFontMetrics(forTextStyle: style).scaledFont(for: font)
    }

    static func dogeSans(style: UIFont.TextStyle) -> UIFont {
        var fontSize: CGFloat
        switch style {
        case .largeTitle:
            fontSize = 25
        case .headline:
            fontSize = 20
        case .body:
            fontSize = 17
        case .footnote:
            fontSize = 14
        default:
            fontSize = 17
        }
        guard let customFont = UIFont(name: "DogeSans-Regular", size: fontSize) else {
            return .preferredFont(forTextStyle: style)
        }
        return UIFontMetrics(forTextStyle: style).scaledFont(for: customFont)
    }
}
