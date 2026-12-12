//
//  RichListCell.swift
//  DogecoinExplorer
//

import UIKit

/// One of the richest addresses: rank and name, then balance and share of the supply.
final class RichListCell: UITableViewCell {
    static let identifier = "rich.list.cell.identifier"

    // MARK: - UI Elements
    private let rankLabel = RichListCell.makeLabel(style: .headline, color: R.Colors.lightGray)
    private let nameLabel = RichListCell.makeLabel(style: .headline, color: .white)
    private let balanceLabel = RichListCell.makeLabel(style: .footnote, color: R.Colors.lightGray)
    private let shareLabel = RichListCell.makeLabel(style: .footnote, color: R.Colors.lightGray, alignment: .right)
    /// Hidden on a row without an address to open.
    private let chevronView = DisclosureChevronView()

    // MARK: - Init
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        configureAppearance()
    }

    required init?(coder: NSCoder) {
        fatalError("storyboards are incompatible with truth and beauty")
    }

    // MARK: - Public Methods
    func configure(with row: RichListRow) {
        rankLabel.text = row.rank
        nameLabel.text = row.name
        nameLabel.font = row.nameIsAddress ? .monospaced(style: .headline) : .dogeSans(style: .headline)
        balanceLabel.text = row.balance
        shareLabel.text = row.share
        accessibilityLabel = row.accessibilityLabel
        accessibilityTraits = row.isSelectable ? .button : .staticText
        chevronView.isHidden = !row.isSelectable
    }
}

// MARK: - Private Methods
private extension RichListCell {
    static func makeLabel(style: UIFont.TextStyle, color: UIColor, alignment: NSTextAlignment = .left) -> UILabel {
        let label = UILabel()
        label.font = .dogeSans(style: style)
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        label.textColor = color
        label.textAlignment = alignment
        return label
    }

    func configureAppearance() {
        backgroundColor = .clear
        selectionStyle = .none
        isAccessibilityElement = true

        var configuration = UIBackgroundConfiguration.listPlainCell()
        configuration.backgroundInsets = NSDirectionalEdgeInsets(top: 5, leading: 0, bottom: 5, trailing: 0)
        configuration.backgroundColor = R.Colors.elementBackground
        configuration.cornerRadius = R.Layout.cornerRadius
        backgroundConfiguration = configuration

        let topStack = UIStackView(arrangedSubviews: [rankLabel, nameLabel])
        topStack.spacing = R.Spacing.small
        topStack.alignment = .firstBaseline
        rankLabel.setContentHuggingPriority(.required, for: .horizontal)
        rankLabel.setContentCompressionResistancePriority(.required, for: .horizontal)

        let bottomStack = UIStackView(arrangedSubviews: [balanceLabel, shareLabel])
        bottomStack.spacing = R.Spacing.small
        bottomStack.alignment = .firstBaseline
        shareLabel.setContentHuggingPriority(.required, for: .horizontal)
        shareLabel.setContentCompressionResistancePriority(.required, for: .horizontal)

        let containerStack = UIStackView(arrangedSubviews: [topStack, bottomStack])
        containerStack.axis = .vertical
        containerStack.spacing = 4

        let rowStack = UIStackView(arrangedSubviews: [containerStack, chevronView])
        rowStack.translatesAutoresizingMaskIntoConstraints = false
        rowStack.alignment = .center
        rowStack.spacing = R.Spacing.small

        contentView.addSubview(rowStack)
        NSLayoutConstraint.activate([
            rowStack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 25),
            rowStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: R.Spacing.medium),
            rowStack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -R.Spacing.medium),
            rowStack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -25)
        ])
    }
}
