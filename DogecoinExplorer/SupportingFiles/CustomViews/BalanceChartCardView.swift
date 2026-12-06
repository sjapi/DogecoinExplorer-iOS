//
//  BalanceChartCardView.swift
//  DogecoinExplorer
//

import SwiftUI
import UIKit

/// The balance of an address over its loaded transactions, and how far back that goes.
final class BalanceChartCardView: UIView {
    /// Add it as a child of the screen's view controller.
    let hostingController = UIHostingController(rootView: LineChartView(data: LineChartData(title: "Balance", points: [])))

    // MARK: - UI Elements
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = "Balance history"
        label.font = .dogeSans(style: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .white
        label.numberOfLines = 0
        label.accessibilityTraits = .header
        return label
    }()

    private let captionLabel: UILabel = {
        let label = UILabel()
        label.font = .dogeSans(style: .footnote)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = R.Colors.lightGray
        label.numberOfLines = 0
        return label
    }()

    // MARK: - Init
    override init(frame: CGRect) {
        super.init(frame: frame)
        configureAppearance()
    }

    required init?(coder: NSCoder) {
        fatalError("storyboards are incompatible with truth and beauty")
    }

    // MARK: - Public Methods
    func configure(history: BalanceHistory) {
        isHidden = !history.canBeDrawn
        guard history.canBeDrawn else { return }
        hostingController.rootView = LineChartView(data: Self.chartData(for: history))
        captionLabel.text = history.caption
    }

    static func chartData(for history: BalanceHistory) -> LineChartData {
        let points = history.points.enumerated().map { index, point in
            LineChartPoint(
                date: Date(timeIntervalSince1970: TimeInterval(point.time)),
                value: NSDecimalNumber(decimal: point.balance).doubleValue,
                valueText: "\(point.balance)".formatNumberString(),
                dateText: index == history.points.count - 1 ? "Now" : point.time.formatUnixTime(style: .shorten)
            )
        }
        return LineChartData(title: "Balance", points: points, style: .step)
    }
}

// MARK: - Private Methods
private extension BalanceChartCardView {
    func configureAppearance() {
        backgroundColor = R.Colors.elementBackground
        layer.cornerRadius = R.Layout.cornerRadius
        layer.masksToBounds = true
        isHidden = true

        hostingController.view.backgroundColor = .clear
        hostingController.sizingOptions = .intrinsicContentSize

        let stack = UIStackView(arrangedSubviews: [titleLabel, hostingController.view, captionLabel])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = R.Spacing.small

        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor, constant: R.Spacing.medium),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: R.Spacing.medium),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -R.Spacing.medium),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -R.Spacing.medium)
        ])
    }
}
