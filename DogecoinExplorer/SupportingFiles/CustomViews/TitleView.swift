//
//  TitleView.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 18.05.2023.
//

import UIKit

final class TitleView: UIView {
    private let titleLabel = UILabel()
    private let height: CGFloat
    
    // MARK: - Init
    init(title: String, height: CGFloat) {
        self.height = height
        super.init(frame: .zero)
        self.titleLabel.text = title
        configureAppearance()
    }
    
    required init?(coder: NSCoder) {
        fatalError("storyboards are incompatible with truth and beauty")
    }
    
    // MARK: - Private Methods
    private func configureAppearance() {
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = .dogeSans(style: .body)
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.textColor = .white
        titleLabel.textAlignment = .center
        titleLabel.numberOfLines = 0
        
        addSubview(titleLabel)
        
        NSLayoutConstraint.activate([
            self.heightAnchor.constraint(greaterThanOrEqualToConstant: height),
            titleLabel.topAnchor.constraint(greaterThanOrEqualTo: self.topAnchor),
            titleLabel.leadingAnchor.constraint(greaterThanOrEqualTo: self.leadingAnchor, constant: 10),
            titleLabel.centerXAnchor.constraint(equalTo: self.centerXAnchor),
            titleLabel.bottomAnchor.constraint(equalTo: self.bottomAnchor, constant: -5)
        ])
    }
}
