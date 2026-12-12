//
//  TitleView.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 18.05.2023.
//

import UIKit

/// The title of a section, above a list. `TitleView.makeLabel()` is the same title inside a card.
final class TitleView: UIView {
    enum Style {
        /// "Transactions", "Latest blocks".
        case section
        /// A sentence about the list under it.
        case caption
    }
    
    private let titleLabel: UILabel
    private let height: CGFloat
    private let inset: CGFloat
    
    // MARK: - Init
    /// `inset`: from the sides, to stand above the text of the cards under it.
    init(title: String, height: CGFloat, style: Style = .section, inset: CGFloat = R.Spacing.medium) {
        self.height = height
        self.inset = inset
        titleLabel = style == .section ? Self.makeLabel() : Self.makeCaptionLabel()
        super.init(frame: .zero)
        self.titleLabel.text = title
        configureAppearance()
    }
    
    required init?(coder: NSCoder) {
        fatalError("storyboards are incompatible with truth and beauty")
    }
    
    /// The one style of a section title: white, at the leading edge.
    static func makeLabel(color: UIColor = .white) -> UILabel {
        let label = UILabel()
        label.font = .dogeSans(style: .headline)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = color
        label.numberOfLines = 0
        label.accessibilityTraits = .header
        return label
    }
    
    private static func makeCaptionLabel() -> UILabel {
        let label = UILabel()
        label.font = .dogeSans(style: .footnote)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = R.Colors.lightGray
        label.numberOfLines = 0
        return label
    }
    
    // MARK: - Private Methods
    private func configureAppearance() {
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        addSubview(titleLabel)
        
        NSLayoutConstraint.activate([
            self.heightAnchor.constraint(greaterThanOrEqualToConstant: height),
            titleLabel.topAnchor.constraint(greaterThanOrEqualTo: self.topAnchor, constant: R.Spacing.small),
            titleLabel.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: inset),
            titleLabel.trailingAnchor.constraint(equalTo: self.trailingAnchor, constant: -inset),
            titleLabel.bottomAnchor.constraint(equalTo: self.bottomAnchor, constant: -R.Spacing.small)
        ])
    }
}
