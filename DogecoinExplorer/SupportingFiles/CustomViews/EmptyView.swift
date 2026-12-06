//
//  NoTrackedAddressesView.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 18.05.2023.
//

import UIKit

/// The sad doge with a message: a failed load, or a list with nothing in it yet. The main screen adds a sentence
/// and buttons to it.
final class EmptyView: UIStackView {
    // MARK: - UI Elements
    private let textLabel: UILabel = {
        let label = UILabel()
        label.textColor = .white
        label.font = .dogeSans(style: .largeTitle)
        label.adjustsFontForContentSizeCategory = true
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()
    
    private let detailLabel: UILabel = {
        let label = UILabel()
        label.textColor = R.Colors.lightGray
        label.font = .dogeSans(style: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textAlignment = .center
        label.numberOfLines = 0
        label.isHidden = true
        return label
    }()
    
    private let sadDogImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.image = UIImage(named: "sadDog")
        imageView.contentMode = .scaleAspectFit
        // the picture gives way to the text
        imageView.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        imageView.setContentHuggingPriority(.defaultLow, for: .vertical)
        return imageView
    }()
    
    private let buttonsStack: UIStackView = {
        let stack = UIStackView()
        stack.distribution = .fillEqually
        stack.spacing = R.Spacing.small
        stack.isHidden = true
        return stack
    }()
    
    // MARK: - Init
    override init(frame: CGRect) {
        super.init(frame: frame)
        configureAppearance()
    }
    
    required init(coder: NSCoder) {
        fatalError("storyboards are incompatible with truth and beauty")
    }
    
    // MARK: - Public Properties
    var text: String = "" {
        didSet {
            textLabel.text = text
        }
    }
    
    /// A sentence under the title.
    var detail: String? {
        didSet {
            detailLabel.text = detail
            detailLabel.isHidden = detail == nil
        }
    }
    
    // MARK: - Public Methods
    /// Adds a button under the text; the first one is the primary.
    @discardableResult
    func addButton(title: String, systemImage: String, accessibilityLabel: String) -> UIButton {
        let isPrimary = buttonsStack.arrangedSubviews.isEmpty
        var configuration = UIButton.Configuration.filled()
        configuration.title = title
        configuration.image = UIImage(systemName: systemImage)
        configuration.imagePadding = 8
        configuration.preferredSymbolConfigurationForImage = .init(textStyle: .body)
        configuration.baseBackgroundColor = isPrimary ? R.Colors.accent : R.Colors.elementBackground
        configuration.baseForegroundColor = isPrimary ? .black : .white
        configuration.background.cornerRadius = R.Layout.cornerRadius
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 16, leading: 12, bottom: 16, trailing: 12)
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = .dogeSans(style: .body)
            return outgoing
        }
        let button = UIButton(configuration: configuration)
        button.accessibilityLabel = accessibilityLabel
        buttonsStack.addArrangedSubview(button)
        buttonsStack.isHidden = false
        return button
    }
    
    // MARK: - Private Methods
    private func configureAppearance() {
        translatesAutoresizingMaskIntoConstraints = false
        axis = .vertical
        spacing = 15
        
        [sadDogImageView, textLabel, detailLabel, buttonsStack].forEach { addArrangedSubview($0) }
        setCustomSpacing(R.Spacing.small, after: textLabel)
        setCustomSpacing(R.Spacing.medium, after: detailLabel)
        
        // as tall as it was in a 200 point view, where there is room
        let imageHeight = sadDogImageView.heightAnchor.constraint(equalToConstant: 150)
        imageHeight.priority = .defaultLow
        imageHeight.isActive = true
    }
}
