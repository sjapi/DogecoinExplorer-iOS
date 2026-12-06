//
//  DisclosureChevronView.swift
//  DogecoinExplorer
//

import UIKit

/// The one sign that a row opens another screen: at the trailing edge of every such row, and nowhere else.
final class DisclosureChevronView: UIImageView {
    /// `onAccent`: on the hero card, where the gray of the dark cards cannot be seen.
    init(onAccent: Bool = false) {
        super.init(image: UIImage(systemName: "chevron.right"))
        preferredSymbolConfiguration = .init(textStyle: .footnote, scale: .medium)
        tintColor = onAccent ? UIColor.black.withAlphaComponent(0.5) : R.Colors.lightGray
        // the row itself says it is a button
        isAccessibilityElement = false
        setContentHuggingPriority(.required, for: .horizontal)
        setContentCompressionResistancePriority(.required, for: .horizontal)
    }

    required init?(coder: NSCoder) {
        fatalError("storyboards are incompatible with truth and beauty")
    }
}
