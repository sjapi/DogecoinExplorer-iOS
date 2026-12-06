//
//  TransactionInOutputCell.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 21.07.2023.
//

import UIKit

final class TransactionInOutputCell: UITableViewCell {
    static let identifier = "transaction.inputoutput.cell"
    
    private lazy var addressLabel = setupValueLabel()
    private lazy var directionLabel = setupTitleLabel()
    private lazy var amountTitleLabel = setupTitleLabel()
    private lazy var amountValueLabel = setupValueLabel()
    
    // MARK: - Init
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        configureAppearance()
    }
    
    required init?(coder: NSCoder) {
        fatalError("storyboards are incompatible with truth and beauty")
    }
    
    // MARK: - Public Methods
    func configure(isOutput: Bool, address: String, amount: String) {
        directionLabel.text = isOutput ? "To:" : "From:"
        amountTitleLabel.text = "Amount:"
        amountValueLabel.text = amount
        
        let underlinedAddress: NSAttributedString = address.getUnderlinedString()
        addressLabel.attributedText = underlinedAddress
        addressLabel.textColor = R.Colors.accent
    }
    
    // MARK: - Private Methods
    private func configureAppearance() {
        backgroundColor = R.Colors.elementBackground
        selectionStyle = .none
        let stack = UIStackView()
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.distribution = .equalSpacing
        stack.axis = .vertical
        stack.spacing = 6
        
        [directionLabel, addressLabel, amountTitleLabel, amountValueLabel].forEach {
            stack.addArrangedSubview($0)
        }
        
        contentView.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 10),
            stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            stack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -10)
        ])
    }
    
    private func setupTitleLabel() -> UILabel {
        let label = UILabel()
        label.text = "..."
        label.font = .dogeSans(style: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = R.Colors.lightGray
        return label
    }
    
    private func setupValueLabel() -> UILabel {
        let label = UILabel()
        label.text = "..."
        label.font = .dogeSans(style: .headline)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .white
        label.numberOfLines = 0
        return label
    }
}
