//
//  TrackingStateButton.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 16.05.2023.
//

import UIKit

/// "Track address" or "Stop tracking": a small pill under the address card.
final class TrackingStateButton: UIButton {
    // MARK: - Init
    override init(frame: CGRect) {
        super.init(frame: frame)
        configureAppearance()
        
        setNonTrackingState()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        fatalError("storyboards are incompatible with truth and beauty")
    }
    
    var isTracked: Bool = false {
        didSet {
            isTracked ? setTrackingState() : setNonTrackingState()
        }
    }
    
    // MARK: - Private Methods
    private func configureAppearance() {
        configuration = UIButton.Configuration.filled()
        configuration?.cornerStyle = .capsule
        configuration?.contentInsets = NSDirectionalEdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16)
        configuration?.imagePadding = 6
        configuration?.preferredSymbolConfigurationForImage = .init(textStyle: .footnote)
        configuration?.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = .dogeSans(style: .body)
            return outgoing
        }
        // small, and still easy to hit
        heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
    }
    
    private func setTrackingState() {
        configuration?.title = "Stop tracking"
        configuration?.image = UIImage(systemName: "eye.slash.fill")
        configuration?.baseBackgroundColor = R.Colors.elementBackground
        configuration?.baseForegroundColor = .white
    }
    
    private func setNonTrackingState() {
        configuration?.title = "Track address"
        configuration?.image = UIImage(systemName: "eye.fill")
        configuration?.baseBackgroundColor = R.Colors.accent
        configuration?.baseForegroundColor = .black
    }
}
