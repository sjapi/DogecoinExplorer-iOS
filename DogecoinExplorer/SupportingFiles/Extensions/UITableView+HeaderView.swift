//
//  UITableView+HeaderView.swift
//  DogecoinExplorer
//

import UIKit

extension UITableView {
    /// Gives a `tableHeaderView` laid out with Auto Layout the height its content needs at the table's width;
    /// call it from `viewDidLayoutSubviews`.
    func fitTableHeaderView() {
        guard let header = tableHeaderView, bounds.width > 0 else { return }
        let height = header.systemLayoutSizeFitting(
            CGSize(width: bounds.width, height: UIView.layoutFittingCompressedSize.height),
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        ).height
        guard header.frame.width != bounds.width || abs(header.frame.height - height) > 0.5 else { return }
        header.frame = CGRect(x: 0, y: 0, width: bounds.width, height: height)
        tableHeaderView = header
    }
}
