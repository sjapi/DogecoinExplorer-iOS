//
//  TransactionFilterControl.swift
//  DogecoinExplorer
//

import UIKit

/// All / Received / Sent / Pending above the address's transactions.
final class TransactionFilterControl: UISegmentedControl {
    init() {
        super.init(items: TransactionFilter.allCases.map(\.title))
        selectedSegmentIndex = TransactionFilter.all.rawValue
        apportionsSegmentWidthsByContent = true
        backgroundColor = R.Colors.elementBackground
        selectedSegmentTintColor = R.Colors.accent
        accessibilityLabel = "Filter transactions"
        updateFonts()
        // the titles follow the text size
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (self: TransactionFilterControl, _) in
            self.updateFonts()
        }
        heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
    }

    required init?(coder: NSCoder) {
        fatalError("storyboards are incompatible with truth and beauty")
    }

    var selectedFilter: TransactionFilter {
        get { TransactionFilter(rawValue: selectedSegmentIndex) ?? .all }
        set { selectedSegmentIndex = newValue.rawValue }
    }

    private func updateFonts() {
        let font = UIFont.dogeSans(style: .footnote)
        setTitleTextAttributes([.font: font, .foregroundColor: UIColor.white], for: .normal)
        setTitleTextAttributes([.font: font, .foregroundColor: UIColor.black], for: .selected)
    }
}
