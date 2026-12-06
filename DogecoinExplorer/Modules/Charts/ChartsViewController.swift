//
//  ChartsViewController.swift
//  DogecoinExplorer
//

import SwiftUI
import UIKit

/// Price and network charts: pick what to draw and how far back.
final class ChartsViewController: UIViewController {
    private let viewModel: ChartsViewModel

    // MARK: - UI Elements
    private let containerStack: ScrollableStackView = {
        let stack = ScrollableStackView()
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.showsVerticalScrollIndicator = false
        stack.axis = .vertical
        stack.spacing = R.Spacing.small
        return stack
    }()

    private lazy var metricButton: UIButton = {
        var configuration = UIButton.Configuration.filled()
        configuration.baseBackgroundColor = R.Colors.elementBackground
        configuration.baseForegroundColor = .white
        configuration.background.cornerRadius = R.Layout.cornerRadius
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 16, leading: R.Spacing.medium,
                                                              bottom: 16, trailing: R.Spacing.medium)
        configuration.image = UIImage(systemName: "chevron.up.chevron.down")
        configuration.imagePlacement = .trailing
        configuration.imagePadding = R.Spacing.small
        configuration.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(textStyle: .footnote)
        configuration.titleLineBreakMode = .byWordWrapping
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = .dogeSans(style: .headline)
            return outgoing
        }
        let button = UIButton(configuration: configuration)
        button.accessibilityIdentifier = "charts.metric"
        button.accessibilityHint = "Chooses what the chart shows"
        button.showsMenuAsPrimaryAction = true
        button.contentHorizontalAlignment = .leading
        return button
    }()

    private lazy var rangeControl: UISegmentedControl = {
        let control = UISegmentedControl(items: ChartRange.allCases.map(\.title))
        control.selectedSegmentTintColor = R.Colors.accent
        control.backgroundColor = R.Colors.elementBackground
        control.setTitleTextAttributes([.font: UIFont.dogeSans(style: .body), .foregroundColor: UIColor.white], for: .normal)
        control.setTitleTextAttributes([.font: UIFont.dogeSans(style: .body), .foregroundColor: UIColor.black], for: .selected)
        control.accessibilityLabel = "Range"
        control.addTarget(self, action: #selector(rangeDidChange), for: .valueChanged)
        return control
    }()

    private let chartCard: UIView = {
        let view = UIView()
        view.backgroundColor = R.Colors.elementBackground
        view.layer.cornerRadius = R.Layout.cornerRadius
        view.layer.masksToBounds = true
        return view
    }()

    private let chartHost = UIHostingController(rootView: LineChartView(data: LineChartData(title: "", points: [])))

    private let spinner: UIActivityIndicatorView = {
        let spinner = UIActivityIndicatorView(style: .large)
        spinner.color = .white
        spinner.hidesWhenStopped = true
        spinner.accessibilityLabel = "Loading the chart"
        return spinner
    }()

    private let messageLabel: UILabel = {
        let label = UILabel()
        label.font = .dogeSans(style: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = R.Colors.lightGray
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()

    private lazy var retryButton: UIButton = {
        var configuration = UIButton.Configuration.filled()
        configuration.baseBackgroundColor = R.Colors.accent
        configuration.baseForegroundColor = .black
        configuration.background.cornerRadius = R.Layout.cornerRadius
        configuration.title = "Try again"
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = .dogeSans(style: .body)
            return outgoing
        }
        let button = UIButton(configuration: configuration)
        button.addTarget(self, action: #selector(retryDidTap), for: .touchUpInside)
        return button
    }()

    private let footnoteLabel: UILabel = {
        let label = UILabel()
        label.font = .dogeSans(style: .footnote)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = R.Colors.lightGray
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()

    // MARK: - Init
    init(viewModel: ChartsViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("storyboards are incompatible with truth and beauty")
    }

    // MARK: - View Life Cycle
    override func viewDidLoad() {
        super.viewDidLoad()
        configureAppearance()
        configureLayout()
        bindStates()
        viewModel.viewDidLoad()
    }
}

// MARK: - Private Methods
private extension ChartsViewController {
    func configureAppearance() {
        navigationItem.title = "Charts"
        view.backgroundColor = R.Colors.background
        navigationItem.backButtonDisplayMode = .minimal
        navigationController?.navigationBar.titleTextAttributes = [.font: UIFont.dogeSans(style: .body)]

        rangeControl.selectedSegmentIndex = ChartRange.allCases.firstIndex(of: viewModel.selectedRange) ?? 0
        showSelectedMetric()
        metricButton.menu = UIMenu(title: "Chart", children: ChartMetric.allCases.map { metric in
            UIAction(title: metric.title) { [weak self] _ in
                self?.viewModel.select(metric: metric)
                self?.showSelectedMetric()
            }
        })
    }

    func configureLayout() {
        view.addSubview(containerStack)
        NSLayoutConstraint.activate([
            containerStack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            containerStack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: R.Spacing.small),
            containerStack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -R.Spacing.small),
            containerStack.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        [metricButton, rangeControl, chartCard, footnoteLabel].forEach {
            containerStack.addArrangedSubview($0)
        }

        addChild(chartHost)
        chartHost.view.backgroundColor = .clear
        chartHost.sizingOptions = .intrinsicContentSize
        chartHost.didMove(toParent: self)

        let messageStack = UIStackView(arrangedSubviews: [messageLabel, retryButton])
        messageStack.axis = .vertical
        messageStack.alignment = .center
        messageStack.spacing = R.Spacing.small

        [chartHost.view, spinner, messageStack].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            chartCard.addSubview($0)
        }
        let inset = R.Spacing.medium
        NSLayoutConstraint.activate([
            rangeControl.heightAnchor.constraint(greaterThanOrEqualToConstant: 36),
            chartCard.heightAnchor.constraint(greaterThanOrEqualToConstant: 320),

            chartHost.view.topAnchor.constraint(equalTo: chartCard.topAnchor, constant: inset),
            chartHost.view.leadingAnchor.constraint(equalTo: chartCard.leadingAnchor, constant: inset),
            chartHost.view.trailingAnchor.constraint(equalTo: chartCard.trailingAnchor, constant: -inset),
            chartHost.view.bottomAnchor.constraint(equalTo: chartCard.bottomAnchor, constant: -inset),

            spinner.centerXAnchor.constraint(equalTo: chartCard.centerXAnchor),
            spinner.centerYAnchor.constraint(equalTo: chartCard.centerYAnchor),

            messageStack.centerYAnchor.constraint(equalTo: chartCard.centerYAnchor),
            messageStack.leadingAnchor.constraint(equalTo: chartCard.leadingAnchor, constant: inset),
            messageStack.trailingAnchor.constraint(equalTo: chartCard.trailingAnchor, constant: -inset),
            messageStack.topAnchor.constraint(greaterThanOrEqualTo: chartCard.topAnchor, constant: inset),
            messageStack.bottomAnchor.constraint(lessThanOrEqualTo: chartCard.bottomAnchor, constant: -inset)
        ])
    }

    func bindStates() {
        viewModel.observableViewState.bind { [weak self] state in
            self?.show(state)
        }
        show(viewModel.observableViewState.value)
    }

    func show(_ state: ChartsViewState) {
        chartHost.view.isHidden = true
        messageLabel.isHidden = true
        retryButton.isHidden = true
        footnoteLabel.isHidden = true
        spinner.stopAnimating()

        switch state {
        case .loading:
            spinner.startAnimating()
        case .loaded(let data, let footnote):
            chartHost.rootView = LineChartView(data: data)
            chartHost.view.isHidden = false
            footnoteLabel.text = footnote
            footnoteLabel.isHidden = false
        case .empty:
            messageLabel.text = "No data for this range"
            messageLabel.isHidden = false
        case .failed(let text):
            messageLabel.text = text
            messageLabel.isHidden = false
            retryButton.isHidden = false
        }
    }

    func showSelectedMetric() {
        metricButton.configuration?.title = viewModel.selectedMetric.title
        metricButton.accessibilityLabel = "Chart: \(viewModel.selectedMetric.title)"
    }
}

// MARK: - Actions
@objc private extension ChartsViewController {
    func rangeDidChange() {
        let ranges = ChartRange.allCases
        guard ranges.indices.contains(rangeControl.selectedSegmentIndex) else { return }
        viewModel.select(range: ranges[rangeControl.selectedSegmentIndex])
    }

    func retryDidTap() {
        viewModel.retry()
    }
}
