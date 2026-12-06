//
//  DisclosureRowControl.swift
//  DogecoinExplorer
//

import UIKit

/// A tappable card row with a title and a chevron that opens another screen.
final class DisclosureRowControl: UIControl {
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = .dogeSans(style: .headline)
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        label.textColor = .white
        return label
    }()

    private let chevronView: UIImageView = {
        let imageView = UIImageView(image: UIImage(systemName: "chevron.right"))
        imageView.preferredSymbolConfiguration = .init(textStyle: .body)
        imageView.tintColor = R.Colors.lightGray
        imageView.setContentHuggingPriority(.required, for: .horizontal)
        imageView.setContentCompressionResistancePriority(.required, for: .horizontal)
        return imageView
    }()

    // MARK: - Init
    init(title: String) {
        super.init(frame: .zero)
        titleLabel.text = title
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

        let stack = UIStackView(arrangedSubviews: [titleLabel, chevronView])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.alignment = .center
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
