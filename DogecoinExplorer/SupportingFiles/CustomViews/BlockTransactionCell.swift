//
//  BlockTransactionCell.swift
//  DogecoinExplorer
//

import UIKit

/// One transaction of a block: its id, cut in the middle, and "Coinbase" for the first.
final class BlockTransactionCell: UITableViewCell {
    static let identifier = "block.transaction.cell.identifier"

    // MARK: - UI Elements
    private let hashLabel: UILabel = {
        let label = UILabel()
        label.font = .dogeSans(style: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .white
        label.lineBreakMode = .byTruncatingMiddle
        return label
    }()

    private let subtitleLabel: UILabel = {
        let label = UILabel()
        label.font = .dogeSans(style: .footnote)
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        label.textColor = R.Colors.accent
        return label
    }()

    private let chevronView: UIImageView = {
        let imageView = UIImageView(image: UIImage(systemName: "chevron.right"))
        imageView.preferredSymbolConfiguration = .init(textStyle: .footnote)
        imageView.tintColor = R.Colors.lightGray
        imageView.setContentHuggingPriority(.required, for: .horizontal)
        imageView.setContentCompressionResistancePriority(.required, for: .horizontal)
        return imageView
    }()

    // MARK: - Init
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        configureAppearance()
    }

    required init?(coder: NSCoder) {
        fatalError("storyboards are incompatible with truth and beauty")
    }

    // MARK: - Public Methods
    func configure(with row: BlockTransactionRow) {
        hashLabel.text = row.title
        subtitleLabel.text = row.subtitle
        subtitleLabel.isHidden = row.subtitle == nil
        accessibilityLabel = row.accessibilityLabel
    }

    // MARK: - Private Methods
    private func configureAppearance() {
        backgroundColor = .clear
        selectionStyle = .none
        isAccessibilityElement = true
        accessibilityTraits = .button

        var configuration = UIBackgroundConfiguration.listPlainCell()
        configuration.backgroundInsets = NSDirectionalEdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0)
        configuration.backgroundColor = R.Colors.elementBackground
        configuration.cornerRadius = R.Layout.cornerRadius
        backgroundConfiguration = configuration

        let textStack = UIStackView(arrangedSubviews: [hashLabel, subtitleLabel])
        textStack.axis = .vertical
        textStack.spacing = 2
        let containerStack = UIStackView(arrangedSubviews: [textStack, chevronView])
        containerStack.translatesAutoresizingMaskIntoConstraints = false
        containerStack.alignment = .center
        containerStack.spacing = R.Spacing.small

        contentView.addSubview(containerStack)
        NSLayoutConstraint.activate([
            containerStack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 4 + R.Spacing.medium * 0.75),
            containerStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: R.Spacing.medium),
            containerStack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -R.Spacing.medium),
            containerStack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -(4 + R.Spacing.medium * 0.75))
        ])
    }
}
