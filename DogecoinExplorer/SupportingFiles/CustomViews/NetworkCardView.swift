//
//  NetworkCardView.swift
//  DogecoinExplorer
//

import UIKit

/// A titled card of title-value rows: the accent card at the top of a screen, or a plain one under it.
final class NetworkCardView: UIView {
    private let containerStack: UIStackView = {
        let stack = UIStackView()
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = R.Spacing.small
        return stack
    }()

    // MARK: - Init
    override init(frame: CGRect) {
        super.init(frame: frame)
        layer.cornerRadius = R.Layout.cornerRadius
        layer.masksToBounds = true

        addSubview(containerStack)
        NSLayoutConstraint.activate([
            containerStack.topAnchor.constraint(equalTo: topAnchor, constant: R.Spacing.medium),
            containerStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: R.Spacing.medium),
            containerStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -R.Spacing.medium),
            containerStack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -R.Spacing.medium)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("storyboards are incompatible with truth and beauty")
    }

    // MARK: - Public Methods
    func configure(with card: NetworkCard) {
        containerStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let highlighted = card.style == .highlighted
        backgroundColor = highlighted ? R.Colors.accent : R.Colors.elementBackground
        let titleColor: UIColor = highlighted ? .black : R.Colors.lightGray
        let valueColor: UIColor = highlighted ? .black : .white

        let titleLabel = Self.makeLabel(style: .title3, color: highlighted ? .black : R.Colors.accent)
        titleLabel.text = card.title
        titleLabel.isAccessibilityElement = true
        titleLabel.accessibilityLabel = card.title
        titleLabel.accessibilityTraits = .header
        containerStack.addArrangedSubview(titleLabel)

        for row in card.rows {
            containerStack.addArrangedSubview(Row(row: row, titleColor: titleColor, valueColor: valueColor))
        }
    }

    fileprivate static func makeLabel(style: UIFont.TextStyle, color: UIColor) -> UILabel {
        let label = UILabel()
        label.font = .dogeSans(style: style)
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        label.textColor = color
        return label
    }
}

// MARK: - Row
private extension NetworkCardView {
    /// The title on the left and the value on the right; one under the other with accessibility text sizes.
    final class Row: UIStackView {
        init(row: NetworkCard.Row, titleColor: UIColor, valueColor: UIColor) {
            super.init(frame: .zero)
            let titleLabel = NetworkCardView.makeLabel(style: .body, color: titleColor)
            titleLabel.text = row.title
            let valueLabel = NetworkCardView.makeLabel(style: .headline, color: valueColor)
            valueLabel.text = row.value
            valueLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
            valueLabel.setContentHuggingPriority(.required, for: .horizontal)
            [titleLabel, valueLabel].forEach { addArrangedSubview($0) }

            spacing = R.Spacing.small
            isAccessibilityElement = true
            accessibilityLabel = "\(row.title), \(row.value)"
            updateAxis()
            registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (self: Row, _) in
                self.updateAxis()
            }
        }

        required init(coder: NSCoder) {
            fatalError("storyboards are incompatible with truth and beauty")
        }

        private func updateAxis() {
            let vertical = traitCollection.preferredContentSizeCategory.isAccessibilityCategory
            axis = vertical ? .vertical : .horizontal
            alignment = vertical ? .leading : .firstBaseline
            (arrangedSubviews.last as? UILabel)?.textAlignment = vertical ? .left : .right
        }
    }
}
