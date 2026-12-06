//
//  LoaderButton.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 20.04.2023.
//

import UIKit

final class LoaderButton: UIButton {
    private let loader = UIActivityIndicatorView()
    
    // MARK: - Init
    override init(frame: CGRect) {
        super.init(frame: frame)
        configureAppearance()
        configureLoader()
    }
    
    /// A button with another title than "Load more".
    convenience init(title: String) {
        self.init(frame: .zero)
        configuration?.title = title
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        fatalError("storyboards are incompatible with truth and beauty")
    }
    
    // MARK: - Public Methods
    func startLoading() {
        isUserInteractionEnabled = false
        loader.startAnimating()
        titleLabel?.alpha = 0
        imageView?.alpha = 0
    }
    
    func stopLoading() {
        isUserInteractionEnabled = true
        loader.stopAnimating()
        titleLabel?.alpha = 1
        imageView?.alpha = 1
    }
    
    // MARK: - Private Methods
    private func configureAppearance() {
        configuration = UIButton.Configuration.filled()
        configuration?.baseBackgroundColor = R.Colors.elementBackground
        configuration?.baseForegroundColor = .white
        configuration?.contentInsets = NSDirectionalEdgeInsets(top: 20, leading: 0, bottom: 20, trailing: 0)
        configuration?.background.cornerRadius = R.Layout.cornerRadius
        configuration?.title = "Load more"
        configuration?.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = .dogeSans(style: .body)
            return outgoing
        }
    }
    
    private func configureLoader() {
        loader.hidesWhenStopped = true
        loader.translatesAutoresizingMaskIntoConstraints = false
        
        addSubview(loader)
        NSLayoutConstraint.activate([
            loader.centerXAnchor.constraint(equalTo: self.centerXAnchor),
            loader.centerYAnchor.constraint(equalTo: self.centerYAnchor)
        ])
    }
}

