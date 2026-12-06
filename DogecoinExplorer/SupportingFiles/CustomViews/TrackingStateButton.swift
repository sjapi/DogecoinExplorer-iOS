//
//  TrackingStateButton.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 16.05.2023.
//

import UIKit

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
        configuration?.contentInsets = NSDirectionalEdgeInsets(top: 20, leading: 0, bottom: 20, trailing: 0)
        configuration?.background.cornerRadius = R.Layout.cornerRadius
        configuration?.imagePadding = 5
        configuration?.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = .dogeSans(style: .body)
            return outgoing
        }
    }
    
    private func setTrackingState() {
        configuration?.title = "Delete tracking"
        configuration?.image = UIImage(systemName: "eye.slash.fill")
        configuration?.baseBackgroundColor = R.Colors.elementBackground
        configuration?.baseForegroundColor = .white
    }
    
    private func setNonTrackingState() {
        configuration?.title = "Add tracking"
        configuration?.image = UIImage(systemName: "eye.fill")
        configuration?.baseBackgroundColor = R.Colors.accent
        configuration?.baseForegroundColor = .black
    }
}
