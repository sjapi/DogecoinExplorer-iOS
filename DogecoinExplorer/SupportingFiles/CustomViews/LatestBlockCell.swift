//
//  LatestBlockCell.swift
//  DogecoinExplorer
//

import UIKit

/// One of the newest blocks: height and age, then size and miner.
final class LatestBlockCell: UITableViewCell {
    static let identifier = "latest.block.cell.identifier"

    // MARK: - UI Elements
    private let heightLabel = LatestBlockCell.makeLabel(style: .headline, color: .white)
    private let ageLabel = LatestBlockCell.makeLabel(style: .footnote, color: R.Colors.lightGray, alignment: .right)
    private let detailsLabel = LatestBlockCell.makeLabel(style: .footnote, color: R.Colors.lightGray)
    private let minerLabel = LatestBlockCell.makeLabel(style: .footnote, color: R.Colors.lightGray, alignment: .right)

    // MARK: - Init
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        configureAppearance()
    }

    required init?(coder: NSCoder) {
        fatalError("storyboards are incompatible with truth and beauty")
    }

    // MARK: - Public Methods
    func configure(with row: LatestBlockRow) {
        heightLabel.text = row.height
        ageLabel.text = row.age
        detailsLabel.text = row.details
        minerLabel.text = row.miner
        minerLabel.font = row.minerIsAddress ? .monospaced(style: .footnote) : .dogeSans(style: .footnote)
        minerLabel.isHidden = row.miner == nil
        accessibilityLabel = row.accessibilityLabel
    }
}

// MARK: - Private Methods
private extension LatestBlockCell {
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
        accessibilityTraits = .button

        var configuration = UIBackgroundConfiguration.listPlainCell()
        configuration.backgroundInsets = NSDirectionalEdgeInsets(top: 5, leading: 0, bottom: 5, trailing: 0)
        configuration.backgroundColor = R.Colors.elementBackground
        configuration.cornerRadius = R.Layout.cornerRadius
        backgroundConfiguration = configuration

        let topStack = UIStackView(arrangedSubviews: [heightLabel, ageLabel])
        topStack.spacing = R.Spacing.small
        topStack.alignment = .firstBaseline
        let bottomStack = UIStackView(arrangedSubviews: [detailsLabel, minerLabel])
        bottomStack.spacing = R.Spacing.small
        bottomStack.alignment = .firstBaseline
        [ageLabel, detailsLabel].forEach { $0.setContentCompressionResistancePriority(.required, for: .horizontal) }
        [heightLabel, detailsLabel].forEach { $0.setContentHuggingPriority(.required, for: .horizontal) }

        let containerStack = UIStackView(arrangedSubviews: [topStack, bottomStack])
        containerStack.axis = .vertical
        containerStack.spacing = 4

        let rowStack = UIStackView(arrangedSubviews: [containerStack, DisclosureChevronView()])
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
