//
//  TransactionScreenCells.swift
//  DogecoinExplorer
//
//  The cards of the transaction screen.
//

import UIKit

@MainActor
private func makeLabel(style: UIFont.TextStyle, color: UIColor, lines: Int = 0) -> UILabel {
    let label = UILabel()
    label.font = .dogeSans(style: style)
    label.adjustsFontForContentSizeCategory = true
    label.numberOfLines = lines
    label.textColor = color
    return label
}

/// A card cell: the content sits on a rounded background with a gap under it.
class TransactionCardCell: UITableViewCell {
    let cardStack: UIStackView = {
        let stack = UIStackView()
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = R.Spacing.small
        return stack
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .clear
        selectionStyle = .none
        setCardColor(R.Colors.elementBackground)

        contentView.addSubview(cardStack)
        NSLayoutConstraint.activate([
            cardStack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: R.Spacing.medium),
            cardStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: R.Spacing.small + R.Spacing.medium),
            cardStack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -R.Spacing.small - R.Spacing.medium),
            cardStack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -R.Spacing.medium - R.Spacing.small)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("storyboards are incompatible with truth and beauty")
    }

    func setCardColor(_ color: UIColor, border: UIColor? = nil) {
        var configuration = UIBackgroundConfiguration.listPlainCell()
        configuration.backgroundInsets = NSDirectionalEdgeInsets(top: 0, leading: R.Spacing.small, bottom: R.Spacing.small, trailing: R.Spacing.small)
        configuration.backgroundColor = color
        configuration.cornerRadius = R.Layout.cornerRadius
        configuration.strokeColor = border
        configuration.strokeWidth = border == nil ? 0 : 2
        backgroundConfiguration = configuration
    }
}

// MARK: - Header
/// What the transaction did, how settled it is and its hash.
final class TransactionHeaderCell: TransactionCardCell {
    static let identifier = "transaction.header.cell"

    private let titleLabel = makeLabel(style: .body, color: R.Colors.lightGray)
    private let amountLabel = makeLabel(style: .largeTitle, color: .white)
    private let badgeLabel = BadgeLabel()
    private let statusLabel = makeLabel(style: .footnote, color: R.Colors.lightGray)
    private let progressView: UIProgressView = {
        let view = UIProgressView(progressViewStyle: .default)
        view.progressTintColor = .white
        view.trackTintColor = R.Colors.lightGray.withAlphaComponent(0.35)
        view.isAccessibilityElement = false
        return view
    }()
    private let hashTitleLabel = makeLabel(style: .footnote, color: R.Colors.lightGray)
    private let hashLabel = WholeValueLabel(style: .footnote)
    let copyHashButton: UIButton = {
        var configuration = UIButton.Configuration.plain()
        configuration.image = UIImage(systemName: "doc.on.doc")
        configuration.baseForegroundColor = R.Colors.accent
        configuration.preferredSymbolConfigurationForImage = .init(textStyle: .body)
        let button = UIButton(configuration: configuration)
        button.accessibilityLabel = "Copy hash"
        button.setContentHuggingPriority(.required, for: .horizontal)
        button.setContentCompressionResistancePriority(.required, for: .horizontal)
        return button
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        hashTitleLabel.text = "Hash"

        let statusRow = UIStackView(arrangedSubviews: [badgeLabel, statusLabel])
        statusRow.spacing = R.Spacing.small
        statusRow.alignment = .center
        badgeLabel.setContentHuggingPriority(.required, for: .horizontal)
        badgeLabel.setContentCompressionResistancePriority(.required, for: .horizontal)

        let hashText = UIStackView(arrangedSubviews: [hashTitleLabel, hashLabel])
        hashText.axis = .vertical
        hashText.spacing = 2
        let hashRow = UIStackView(arrangedSubviews: [hashText, copyHashButton])
        hashRow.alignment = .center
        hashRow.spacing = R.Spacing.small

        [titleLabel, amountLabel, statusRow, progressView, hashRow].forEach { cardStack.addArrangedSubview($0) }
        cardStack.setCustomSpacing(R.Spacing.medium, after: progressView)
        cardStack.setCustomSpacing(R.Spacing.medium, after: amountLabel)
    }

    required init?(coder: NSCoder) {
        fatalError("storyboards are incompatible with truth and beauty")
    }

    func configure(header: TransactionHeader) {
        titleLabel.text = header.title
        amountLabel.text = header.amount
        amountLabel.accessibilityLabel = "\(header.title), \(header.amount)"
        titleLabel.isAccessibilityElement = false

        statusLabel.text = header.statusText
        let badge: String
        switch header.status {
        case .pending:
            badge = "Pending"
            badgeLabel.configure(text: badge, style: .filled)
        case .confirming:
            badge = "Confirming"
            badgeLabel.configure(text: badge, style: .filled)
        case .confirmed:
            badge = "Confirmed"
            badgeLabel.configure(text: badge, style: .outlined)
        }
        badgeLabel.isAccessibilityElement = false
        statusLabel.accessibilityLabel = "\(badge), \(header.statusText)"
        // the bar shows only while the transaction is not safe yet
        progressView.isHidden = header.status.progress >= 1
        progressView.progress = header.status.progress

        hashLabel.text = header.hash
        hashLabel.accessibilityLabel = "Hash \(header.hash)"
        hashTitleLabel.isAccessibilityElement = false
    }
}

/// A small rounded tag: "Pending", "This address". Neutral: it informs, it is not pressed.
final class BadgeLabel: UILabel {
    enum Style {
        /// A gray outline: a settled state, "Confirmed", "This address".
        case outlined
        /// White: a state still changing, "Pending", "Confirming".
        case filled
    }

    private let insets = UIEdgeInsets(top: 3, left: 8, bottom: 3, right: 8)

    override init(frame: CGRect) {
        super.init(frame: frame)
        font = .dogeSans(style: .footnote)
        adjustsFontForContentSizeCategory = true
        textColor = .black
        layer.cornerRadius = 8
        layer.masksToBounds = true
    }

    required init?(coder: NSCoder) {
        fatalError("storyboards are incompatible with truth and beauty")
    }

    func configure(text: String, style: Style) {
        self.text = text
        switch style {
        case .outlined:
            backgroundColor = .clear
            textColor = R.Colors.lightGray
            layer.borderColor = R.Colors.lightGray.cgColor
            layer.borderWidth = 1
        case .filled:
            backgroundColor = .white
            textColor = .black
            layer.borderWidth = 0
        }
    }

    override func drawText(in rect: CGRect) {
        super.drawText(in: rect.inset(by: insets))
    }

    override var intrinsicContentSize: CGSize {
        let size = super.intrinsicContentSize
        return CGSize(width: size.width + insets.left + insets.right, height: size.height + insets.top + insets.bottom)
    }
}

// MARK: - Details
/// The block, time, fee and size, one row each; the block row opens the block.
final class TransactionDetailsCell: TransactionCardCell {
    static let identifier = "transaction.details.cell"

    /// Called with the index of the tapped link row.
    var onTapRow: ((Int) -> Void)?

    func configure(rows: [TransactionDetailRow]) {
        cardStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for (index, row) in rows.enumerated() {
            let rowView = DetailRowControl(row: row)
            if row.isLink {
                rowView.addAction(UIAction { [weak self] _ in self?.onTapRow?(index) }, for: .touchUpInside)
            }
            cardStack.addArrangedSubview(rowView)
        }
        cardStack.addHorizontalSeparators(of: R.Colors.lightGray.withAlphaComponent(0.3))
    }
}

/// A title and its value; a row that opens a screen ends with the chevron.
private final class DetailRowControl: UIControl {
    private let stack = UIStackView()
    private var valueLabel: UILabel?

    init(row: TransactionDetailRow) {
        super.init(frame: .zero)
        let titleLabel = makeLabel(style: .body, color: R.Colors.lightGray)
        titleLabel.text = row.title
        let valueLabel = makeLabel(style: .headline, color: .white)
        valueLabel.text = row.value
        valueLabel.textAlignment = .right
        valueLabel.setContentCompressionResistancePriority(.defaultHigh + 1, for: .horizontal)
        titleLabel.setContentHuggingPriority(.required, for: .horizontal)

        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.isUserInteractionEnabled = false
        stack.spacing = R.Spacing.small
        stack.alignment = .firstBaseline
        // the chevron stays beside the value when the value goes under the title
        let valueStack = UIStackView(arrangedSubviews: [valueLabel])
        valueStack.spacing = R.Spacing.small
        valueStack.alignment = .center
        if row.isLink {
            valueStack.addArrangedSubview(DisclosureChevronView())
        }
        [titleLabel, valueStack].forEach { stack.addArrangedSubview($0) }
        self.valueLabel = valueLabel
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
        // large text: the value goes under its title
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (self: DetailRowControl, _) in
            self.updateAxis()
        }
        updateAxis()

        isAccessibilityElement = true
        accessibilityLabel = "\(row.title), \(row.value)"
        accessibilityTraits = row.isLink ? .button : .staticText
    }

    required init?(coder: NSCoder) {
        fatalError("storyboards are incompatible with truth and beauty")
    }

    override var isHighlighted: Bool {
        didSet { alpha = isHighlighted ? 0.6 : 1 }
    }

    private func updateAxis() {
        let large = traitCollection.preferredContentSizeCategory >= .extraExtraLarge
        stack.axis = large ? .vertical : .horizontal
        stack.alignment = large ? .leading : .firstBaseline
        valueLabel?.textAlignment = large ? .left : .right
    }
}

// MARK: - Entry
/// An input or output: the address and the amount; the viewed address is outlined and tagged.
final class TransactionEntryCell: TransactionCardCell {
    static let identifier = "transaction.entry.cell"

    private let addressLabel = makeLabel(style: .headline, color: .white)
    private let amountLabel = makeLabel(style: .body, color: R.Colors.lightGray)
    private let tagLabel = BadgeLabel()
    /// Hidden on an entry without an address to open.
    private let chevronView = DisclosureChevronView()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        tagLabel.configure(text: "This address", style: .outlined)
        let tagRow = UIStackView(arrangedSubviews: [tagLabel, UIView()])
        let textStack = UIStackView(arrangedSubviews: [tagRow, addressLabel, amountLabel])
        textStack.axis = .vertical
        textStack.spacing = 6
        let rowStack = UIStackView(arrangedSubviews: [textStack, chevronView])
        rowStack.alignment = .center
        rowStack.spacing = R.Spacing.small
        cardStack.addArrangedSubview(rowStack)
        isAccessibilityElement = true
    }

    required init?(coder: NSCoder) {
        fatalError("storyboards are incompatible with truth and beauty")
    }

    func configure(entry: TransactionEntryRow) {
        addressLabel.text = entry.addressText
        addressLabel.font = entry.address == nil ? .dogeSans(style: .headline) : .monospaced(style: .headline)
        addressLabel.textColor = entry.address == nil ? R.Colors.lightGray : .white
        amountLabel.text = entry.amount
        amountLabel.textColor = entry.isViewedAddress ? .white : R.Colors.lightGray
        tagLabel.superview?.isHidden = !entry.isViewedAddress
        setCardColor(R.Colors.elementBackground, border: entry.isViewedAddress ? R.Colors.lightGray : nil)

        chevronView.isHidden = !entry.canOpen

        accessibilityLabel = entry.accessibilityLabel
        accessibilityTraits = entry.canOpen ? .button : .staticText
        accessibilityHint = entry.isViewedAddress ? "Goes back to the address" : (entry.canOpen ? "Opens the address" : nil)
    }
}
