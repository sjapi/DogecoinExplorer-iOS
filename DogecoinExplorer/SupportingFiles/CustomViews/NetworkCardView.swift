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

    /// Called when a row that opens a screen is tapped.
    var onTapLink: ((NetworkCard.Row.Link) -> Void)?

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

        let titleLabel = TitleView.makeLabel(color: highlighted ? .black : .white)
        titleLabel.text = card.title
        titleLabel.isAccessibilityElement = true
        titleLabel.accessibilityLabel = card.title
        containerStack.addArrangedSubview(titleLabel)

        for row in card.rows {
            let rowView = Row(row: row, titleColor: titleColor, valueColor: valueColor)
            guard let link = row.link else {
                containerStack.addArrangedSubview(rowView)
                continue
            }
            let control = LinkRowControl(row: row, rowView: rowView, onAccent: highlighted)
            control.addAction(UIAction { [weak self] _ in self?.onTapLink?(link) }, for: .touchUpInside)
            containerStack.addArrangedSubview(control)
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
    /// The title on the left and the value on the right; the value goes under the title when they do not fit side by side.
    final class Row: UIStackView {
        private let titleLabel: UILabel
        private let valueLabel: UILabel

        init(row: NetworkCard.Row, titleColor: UIColor, valueColor: UIColor) {
            titleLabel = NetworkCardView.makeLabel(style: .body, color: titleColor)
            titleLabel.text = row.title
            valueLabel = NetworkCardView.makeLabel(style: .headline, color: valueColor)
            if row.isMonospaced {
                valueLabel.font = .monospaced(style: .headline)
            }
            valueLabel.text = row.value
            super.init(frame: .zero)
            // side by side the value keeps its width and the title wraps
            valueLabel.setContentHuggingPriority(.required, for: .horizontal)
            valueLabel.setContentCompressionResistancePriority(.defaultHigh + 1, for: .horizontal)
            titleLabel.setContentCompressionResistancePriority(.defaultHigh - 1, for: .horizontal)
            [titleLabel, valueLabel].forEach { addArrangedSubview($0) }

            spacing = R.Spacing.small
            isAccessibilityElement = true
            accessibilityLabel = "\(row.title), \(row.value)"
            setVertical(false)
        }

        required init(coder: NSCoder) {
            fatalError("storyboards are incompatible with truth and beauty")
        }

        override func layoutSubviews() {
            super.layoutSubviews()
            guard bounds.width > 0 else { return }
            let unlimited = CGSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude)
            let sideBySideWidth = titleLabel.sizeThatFits(unlimited).width + spacing + valueLabel.sizeThatFits(unlimited).width
            let vertical = sideBySideWidth > bounds.width
            guard vertical != (axis == .vertical) else { return }
            setVertical(vertical)
            super.layoutSubviews()
            superview?.setNeedsLayout()
        }

        private func setVertical(_ vertical: Bool) {
            axis = vertical ? .vertical : .horizontal
            alignment = vertical ? .leading : .firstBaseline
            valueLabel.textAlignment = vertical ? .left : .right
            // side by side means it fits on one line; stacked, a value wider than the card wraps
            valueLabel.numberOfLines = vertical ? 0 : 1
            // squeezed side by side, the title wrapped a letter a line; stacked, it gets the whole width again
            titleLabel.preferredMaxLayoutWidth = vertical ? bounds.width : 0
            titleLabel.invalidateIntrinsicContentSize()
        }
    }
}

// MARK: - Link row
private extension NetworkCardView {
    /// A row that opens a screen: the row, then the chevron.
    final class LinkRowControl: UIControl {
        init(row: NetworkCard.Row, rowView: Row, onAccent: Bool) {
            super.init(frame: .zero)
            let stack = UIStackView(arrangedSubviews: [rowView, DisclosureChevronView(onAccent: onAccent)])
            stack.translatesAutoresizingMaskIntoConstraints = false
            stack.alignment = .center
            stack.spacing = R.Spacing.small
            stack.isUserInteractionEnabled = false
            addSubview(stack)
            NSLayoutConstraint.activate([
                stack.topAnchor.constraint(equalTo: topAnchor),
                stack.leadingAnchor.constraint(equalTo: leadingAnchor),
                stack.trailingAnchor.constraint(equalTo: trailingAnchor),
                stack.bottomAnchor.constraint(equalTo: bottomAnchor)
            ])

            rowView.isAccessibilityElement = false
            isAccessibilityElement = true
            accessibilityLabel = "\(row.title), \(row.value)"
            accessibilityTraits = .button
            switch row.link {
            case .charts: accessibilityHint = "Opens the charts"
            case nil: break
            }
        }

        required init?(coder: NSCoder) {
            fatalError("storyboards are incompatible with truth and beauty")
        }

        override var isHighlighted: Bool {
            didSet { alpha = isHighlighted ? 0.6 : 1 }
        }

        // a thin row is still easy to hit
        override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
            let missing = max(0, 44 - bounds.height)
            return bounds.insetBy(dx: 0, dy: -missing / 2).contains(point)
        }
    }
}
