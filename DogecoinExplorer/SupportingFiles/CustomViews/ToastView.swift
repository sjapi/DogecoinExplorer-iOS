//
//  ToastView.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 18.07.2023.
//

import UIKit

final class ToastView: UIView {
    static var announce: (String) -> Void = { text in
        UIAccessibility.post(notification: .announcement, argument: text)
    }
    
    private static weak var current: ToastView?
    
    private let messageLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.numberOfLines = 0
        label.font = .dogeSans(style: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textAlignment = .left
        label.textColor = .white
        return label
    }()
    
    // MARK: - Init
    init() {
        super.init(frame: .zero)
        configureAppearance()
    }
    
    required init(coder: NSCoder) {
        fatalError("storyboards are incompatible with truth and beauty")
    }
    
    // MARK: - Public Methods
    /// `above`: a bar at the bottom the toast must not cover, such as the tab bar.
    func present(on view: UIView, text: String, above bar: UIView? = nil) {
        ToastView.current?.removeFromSuperview()
        ToastView.current = self
        
        messageLabel.text = text
        
        translatesAutoresizingMaskIntoConstraints = false
        transform = .init(scaleX: 0.8, y: 0.8)
        alpha = 0
        
        view.addSubview(self)
        NSLayoutConstraint.activate([
            self.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 15),
            self.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -15),
            self.bottomAnchor.constraint(lessThanOrEqualTo: view.safeAreaLayoutGuide.bottomAnchor)
        ])
        if let bar, bar.isDescendant(of: view) {
            bottomAnchor.constraint(equalTo: bar.topAnchor, constant: -R.Spacing.small).isActive = true
        } else {
            bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor).isActive = true
        }
        
        ToastView.announce(text)
        
        UIView.animate(withDuration: 0.6) {
            self.transform = .identity
            self.alpha = 1
        } completion: { [weak self] _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                self?.dismiss()
            }
        }
    }
    
    // MARK: - Private Methods
    private func configureAppearance() {
        backgroundColor = .systemGray5
        layer.cornerRadius = R.Layout.cornerRadius
        
        addSubview(messageLabel)
        NSLayoutConstraint.activate([
            messageLabel.topAnchor.constraint(equalTo: topAnchor, constant: 20),
            messageLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 20),
            messageLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -20),
            messageLabel.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -20)
        ])
    }
    
    private func dismiss() {
        UIView.animate(withDuration: 0.6) {
            self.transform = .init(scaleX: 0.8, y: 0.8)
            self.alpha = 0
        } completion: { _ in
            self.removeFromSuperview()
        }
    }
}

// MARK: - UIViewController + Toast
extension UIViewController {
    /// Shows a toast above the whole screen (window), so it doesn't scroll with table views.
    func showToast(text: String) {
        let hostView: UIView = view.window ?? navigationController?.view ?? view
        let tabBar = tabBarController?.tabBar
        ToastView().present(on: hostView, text: text, above: tabBar?.isHidden == false ? tabBar : nil)
    }
}
