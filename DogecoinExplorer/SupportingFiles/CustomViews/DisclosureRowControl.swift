//
//  DisclosureRowControl.swift
//  DogecoinExplorer
//

import UIKit

/// A tappable tile that opens another screen: an icon, a title and the chevron.
final class DisclosureRowControl: UIControl {
    private let iconView: UIImageView = {
        let imageView = UIImageView()
        imageView.preferredSymbolConfiguration = .init(textStyle: .title2)
        imageView.tintColor = .white
        imageView.contentMode = .left
        return imageView
    }()

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = .dogeSans(style: .headline)
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        label.textColor = .white
        return label
    }()

    private let chevronView = DisclosureChevronView()

    // MARK: - Init
    init(title: String, systemImage: String? = nil) {
        super.init(frame: .zero)
        titleLabel.text = title
        iconView.image = systemImage.flatMap { UIImage(systemName: $0) }
        iconView.isHidden = systemImage == nil
        configureAppearance()
    }

    required init?(coder: NSCoder) {
        fatalError("storyboards are incompatible with truth and beauty")
    }

    override var isHighlighted: Bool {
        didSet {
            backgroundColor = isHighlighted ? R.Colors.elementBackground.withAlphaComponent(0.6) : R.Colors.elementBackground
        }
    }

    // MARK: - Private Methods
    private func configureAppearance() {
        backgroundColor = R.Colors.elementBackground
        layer.cornerRadius = R.Layout.cornerRadius
        isAccessibilityElement = true
        accessibilityLabel = titleLabel.text
        accessibilityTraits = .button

        let titleRow = UIStackView(arrangedSubviews: [titleLabel, chevronView])
        titleRow.alignment = .center
        titleRow.spacing = R.Spacing.small

        let stack = UIStackView(arrangedSubviews: [iconView, titleRow])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = R.Spacing.small
        stack.isUserInteractionEnabled = false

        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor, constant: R.Spacing.medium),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: R.Spacing.medium),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -R.Spacing.medium),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -R.Spacing.medium)
        ])
    }
}
