//
//  PortfolioView.swift
//  DogecoinExplorer
//

import UIKit

/// The total of the tracked addresses: an accent card like the address card.
final class PortfolioView: UIView {
    // MARK: - UI Elements
    private let titleLabel = PortfolioView.makeLabel(style: .body, text: "Portfolio")

    let dogeLabel = PortfolioView.makeLabel(style: .largeTitle, text: "...")

    let usdLabel = PortfolioView.makeLabel(style: .body, text: nil)

    let noteLabel = PortfolioView.makeLabel(style: .footnote, text: nil)

    // MARK: - Init
    override init(frame: CGRect) {
        super.init(frame: frame)
        configureAppearance()
    }

    required init?(coder: NSCoder) {
        fatalError("storyboards are incompatible with truth and beauty")
    }

    // MARK: - Public Methods
    func configure(_ state: PortfolioViewState) {
        switch state {
        case .hidden, .loading:
            show(doge: "...", usd: nil, note: nil)
            accessibilityLabel = "Portfolio: loading"
        case .loaded(let portfolio):
            show(doge: portfolio.doge, usd: portfolio.usd, note: portfolio.note)
            accessibilityLabel = portfolio.accessibilityLabel
        case .failed:
            show(doge: "—", usd: nil, note: "Could not load the balances")
            accessibilityLabel = "Portfolio: could not load the balances"
        }
    }
}

// MARK: - Private Methods
private extension PortfolioView {
    static func makeLabel(style: UIFont.TextStyle, text: String?) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .dogeSans(style: style)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .black
        label.numberOfLines = 0
        return label
    }

    func show(doge: String, usd: String?, note: String?) {
        dogeLabel.text = doge
        usdLabel.text = usd
        usdLabel.isHidden = usd == nil
        noteLabel.text = note
        noteLabel.isHidden = note == nil
    }

    func configureAppearance() {
        backgroundColor = R.Colors.accent
        layer.cornerRadius = R.Layout.cornerRadius
        layer.masksToBounds = true
        isAccessibilityElement = true
        accessibilityLabel = "Portfolio: loading"

        let stack = UIStackView(arrangedSubviews: [titleLabel, dogeLabel, usdLabel, noteLabel])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 6
        stack.setCustomSpacing(R.Spacing.small, after: titleLabel)
        usdLabel.isHidden = true
        noteLabel.isHidden = true

        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor, constant: R.Spacing.medium),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: R.Spacing.medium),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -R.Spacing.medium),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -R.Spacing.medium)
        ])
    }
}
