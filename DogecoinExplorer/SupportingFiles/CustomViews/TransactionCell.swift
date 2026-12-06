//
//  TransactionCell.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 23.04.2023.
//

import UIKit

final class TransactionCell: UITableViewCell {
    static let identifier = "transaction.cell.identifier"
    
    // MARK: - UI Elements
    /// An arrow in for received, out for sent.
    private let directionView: UIImageView = {
        let imageView = UIImageView()
        imageView.preferredSymbolConfiguration = .init(textStyle: .footnote, scale: .medium)
        imageView.tintColor = R.Colors.lightGray
        imageView.setContentHuggingPriority(.required, for: .horizontal)
        imageView.setContentCompressionResistancePriority(.required, for: .horizontal)
        return imageView
    }()
    
    private let stateLabel: UILabel = {
        let label = UILabel()
        label.textAlignment = .left
        label.font = .dogeSans(style: .headline)
        label.adjustsFontForContentSizeCategory = true
        return label
    }()
    
    private let sumLabel: UILabel = {
        let label = UILabel()
        label.textAlignment = .right
        label.font = .dogeSans(style: .headline)
        label.adjustsFontForContentSizeCategory = true
        return label
    }()
    
    private let destinationLabel: UILabel = {
        let label = UILabel()
        label.textAlignment = .left
        label.font = .monospaced(style: .footnote)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        return label
    }()
    
    private let dateLabel: UILabel = {
        let label = UILabel()
        label.textAlignment = .right
        label.font = .dogeSans(style: .footnote)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        return label
    }()
    
    private let badgeRow = UIStackView()
    
    private let badgeLabel: BadgeLabel = {
        let label = BadgeLabel()
        label.setContentHuggingPriority(.required, for: .horizontal)
        label.setContentCompressionResistancePriority(.required, for: .horizontal)
        return label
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
    func configure(viewModel: TransactionCellViewModel) {
        stateLabel.text = viewModel.style.rawValue.capitalized
        directionView.image = UIImage(systemName: viewModel.style == .sent ? "arrow.up.right" : "arrow.down.left")
        sumLabel.textColor = viewModel.style == .sent ? R.Colors.sent : R.Colors.received
        sumLabel.text = viewModel.value
        dateLabel.text = viewModel.date
        destinationLabel.text = viewModel.hash
        badgeLabel.configure(text: viewModel.badge ?? "", style: .filled)
        badgeRow.isHidden = viewModel.badge == nil
        
        accessibilityLabel = [stateLabel.text, viewModel.badge, sumLabel.text, dateLabel.text, destinationLabel.text]
            .compactMap { $0 }
            .joined(separator: ", ")
    }
}

// MARK: - Private Methods
private extension TransactionCell {
    func configureAppearance() {
        backgroundColor = .clear
        selectionStyle = .none
        isAccessibilityElement = true
        accessibilityTraits = .button
        
        var configuration = UIBackgroundConfiguration.listPlainCell()
        configuration.backgroundInsets = NSDirectionalEdgeInsets(top: 5, leading: 0, bottom: 5, trailing: 0)
        configuration.backgroundColor = R.Colors.elementBackground
        configuration.cornerRadius = R.Layout.cornerRadius
        backgroundConfiguration =  configuration
        
        
        let containerStack = UIStackView()
        containerStack.distribution = .fillEqually
        containerStack.axis = .vertical
        containerStack.spacing = 4
        
        let topStack = UIStackView()
        topStack.axis = .horizontal
        topStack.alignment = .center
        topStack.spacing = 6
    
        let bottomStack = UIStackView()
        bottomStack.axis = .horizontal
    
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
        
        [directionView, stateLabel, sumLabel].forEach { topStack.addArrangedSubview($0) }
        
        [destinationLabel, dateLabel].forEach { bottomStack.addArrangedSubview($0) }
        
        // its own line: never squeezes the amount, even with large text
        badgeRow.addArrangedSubview(badgeLabel)
        badgeRow.addArrangedSubview(UIView())
        [topStack, bottomStack, badgeRow].forEach { containerStack.addArrangedSubview($0) }
    }
}
