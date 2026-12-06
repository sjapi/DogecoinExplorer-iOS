//
//  InformationSectionView.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 20.07.2023.
//

import UIKit

final class InformationSectionView: UIStackView {
    // MARK: - UI Elements
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = "..."
        label.font = .dogeSans(style: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .black
        return label
    }()
    
    private let valueLabel: UILabel
    
    // MARK: - Public Properties
    var value: String = "..." {
        didSet {
            valueLabel.text = value
        }
    }
    
    // MARK: - Init
    /// `isWholeValue`: the value is a whole hash or address.
    init(title: String, isWholeValue: Bool = false) {
        if isWholeValue {
            valueLabel = WholeValueLabel(style: .headline, color: .black)
        } else {
            valueLabel = UILabel()
            valueLabel.font = .dogeSans(style: .headline)
            valueLabel.adjustsFontForContentSizeCategory = true
            valueLabel.numberOfLines = 0
            valueLabel.textColor = .black
        }
        valueLabel.text = "..."
        super.init(frame: .zero)
        titleLabel.text = title
        configureAppearance()
    }
    
    required init(coder: NSCoder) {
        fatalError("storyboards are incompatible with truth and beauty")
    }
    
    // MARK: - Private Methods
    private func configureAppearance() {
        distribution = .equalSpacing
        axis = .vertical
        spacing = 6
        [titleLabel, valueLabel].forEach { addArrangedSubview($0) }
    }
}
