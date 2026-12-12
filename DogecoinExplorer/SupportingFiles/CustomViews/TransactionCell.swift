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
        // the last resort when a long amount is wider than its own line
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.7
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
    
    /// The direction and the amount: side by side, or the amount under it when large text does not fit.
    private let topStack = UIStackView()
    
    /// The hash and the date, placed the same way.
    private let bottomStack = UIStackView()
    
    private let chevronView = DisclosureChevronView()
    
    private static let directionSpacing: CGFloat = 6
    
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
        
        setNeedsLayout()
        
        accessibilityLabel = [stateLabel.text, viewModel.badge, sumLabel.text, dateLabel.text, destinationLabel.text]
            .compactMap { $0 }
            .joined(separator: ", ")
    }
}

// MARK: - Layout
extension TransactionCell {
    // the table asks for the height before it lays the cell out: the rows are placed for that width first
    override func systemLayoutSizeFitting(_ targetSize: CGSize, withHorizontalFittingPriority horizontalFittingPriority: UILayoutPriority,
                                          verticalFittingPriority: UILayoutPriority) -> CGSize {
        placeRows(cellWidth: targetSize.width)
        return super.systemLayoutSizeFitting(targetSize, withHorizontalFittingPriority: horizontalFittingPriority,
                                             verticalFittingPriority: verticalFittingPriority)
    }
    
    override func layoutSubviews() {
        placeRows(cellWidth: bounds.width)
        super.layoutSubviews()
    }
    
    private func placeRows(cellWidth: CGFloat) {
        guard cellWidth > 0 else { return }
        let available = cellWidth - R.Spacing.medium * 2 - R.Spacing.small - chevronView.intrinsicContentSize.width
        let direction = directionView.intrinsicContentSize.width + Self.directionSpacing + stateLabel.intrinsicContentSize.width
        place(topStack, trailing: sumLabel, leadingWidth: direction, available: available)
        place(bottomStack, trailing: dateLabel, leadingWidth: destinationLabel.intrinsicContentSize.width, available: available)
    }
    
    private func place(_ stack: UIStackView, trailing: UILabel, leadingWidth: CGFloat, available: CGFloat) {
        let needed = leadingWidth + R.Spacing.small + trailing.intrinsicContentSize.width
        let stacked = needed > available
        guard stacked != (stack.axis == .vertical) else { return }
        stack.axis = stacked ? .vertical : .horizontal
        stack.alignment = stacked ? .leading : .center
        trailing.textAlignment = stacked ? .left : .right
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
        containerStack.axis = .vertical
        containerStack.spacing = 4
        
        [topStack, bottomStack].forEach {
            $0.axis = .horizontal
            $0.alignment = .center
            $0.spacing = R.Spacing.small
        }
        let stateRow = UIStackView(arrangedSubviews: [directionView, stateLabel])
        stateRow.alignment = .center
        stateRow.spacing = Self.directionSpacing
        // beside each other the amount and the date keep to the trailing edge
        [stateRow, destinationLabel].forEach { $0.setContentHuggingPriority(.defaultLow - 1, for: .horizontal) }
    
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
        
        [stateRow, sumLabel].forEach { topStack.addArrangedSubview($0) }
        
        [destinationLabel, dateLabel].forEach { bottomStack.addArrangedSubview($0) }
        
        // its own line: never squeezes the amount, even with large text
        badgeRow.addArrangedSubview(badgeLabel)
        badgeRow.addArrangedSubview(UIView())
        [topStack, bottomStack, badgeRow].forEach { containerStack.addArrangedSubview($0) }
    }
}
