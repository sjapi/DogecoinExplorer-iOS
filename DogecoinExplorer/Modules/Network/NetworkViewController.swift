//
//  NetworkViewController.swift
//  DogecoinExplorer
//

import UIKit

final class NetworkViewController: UIViewController {
    let viewModel: NetworkViewModel

    // MARK: - UI Elements
    private let containerStack: ScrollableStackView = {
        let stack = ScrollableStackView()
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.showsVerticalScrollIndicator = false
        stack.alwaysBounceVertical = true
        stack.axis = .vertical
        stack.spacing = R.Spacing.small
        stack.delaysContentTouches = false
        return stack
    }()

    private let cardsStack: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = R.Spacing.small
        return stack
    }()

    private let blocksTitleView = TitleView(title: "Latest blocks", height: 20)

    private lazy var blocksTableView: SelfSizedTableView = {
        let tableView = SelfSizedTableView()
        tableView.register(LatestBlockCell.self, forCellReuseIdentifier: LatestBlockCell.identifier)
        tableView.backgroundColor = .clear
        tableView.showsVerticalScrollIndicator = false
        tableView.isScrollEnabled = false
        tableView.separatorStyle = .none
        tableView.dataSource = self
        tableView.delegate = self
        return tableView
    }()

    private let chartsRow = DisclosureRowControl(title: "Charts", systemImage: "chart.xyaxis.line")

    private let richListRow = DisclosureRowControl(title: "Rich list", systemImage: "list.number")

    /// The two ways further into the network, first on the screen.
    private lazy var tilesStack: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [chartsRow, richListRow])
        stack.distribution = .fillEqually
        stack.spacing = R.Spacing.small
        return stack
    }()

    private let emptyView = EmptyView()

    private let loader = LoaderView()

    // MARK: - Init
    init(viewModel: NetworkViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("storyboards are incompatible with truth and beauty")
    }

    // MARK: - View Life Cycle
    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.title = viewModel.title
        view.backgroundColor = R.Colors.background
        navigationItem.backButtonDisplayMode = .minimal
        configureScrollableStack()
        bindStates()
        viewModel.viewDidLoad()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        viewModel.viewWillAppear()
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        viewModel.viewDidDisappear()
    }
}

// MARK: - Private Methods
private extension NetworkViewController {
    func configureScrollableStack() {
        let refresh = UIRefreshControl()
        refresh.tintColor = R.Colors.lightGray
        refresh.addTarget(self, action: #selector(refreshUI), for: .valueChanged)
        containerStack.refreshControl = refresh

        richListRow.addTarget(self, action: #selector(richListDidTap), for: .touchUpInside)
        chartsRow.addTarget(self, action: #selector(chartsDidTap), for: .touchUpInside)
        emptyView.isHidden = true
        setContentHidden(true)

        view.addSubview(containerStack)
        NSLayoutConstraint.activate([
            containerStack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            containerStack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: R.Spacing.small),
            containerStack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -R.Spacing.small),
            containerStack.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        [emptyView, tilesStack, cardsStack, blocksTitleView, blocksTableView].forEach {
            containerStack.addArrangedSubview($0)
        }
        // very large text: one tile under the other
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (self: NetworkViewController, _) in
            self.updateTilesAxis()
        }
        updateTilesAxis()
    }

    func updateTilesAxis() {
        tilesStack.axis = traitCollection.preferredContentSizeCategory.isAccessibilityCategory ? .vertical : .horizontal
    }

    func setContentHidden(_ hidden: Bool) {
        [tilesStack, cardsStack, blocksTitleView, blocksTableView].forEach { $0.isHidden = hidden }
    }

    func reloadContent() {
        cardsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for card in viewModel.cards {
            let cardView = NetworkCardView()
            cardView.configure(with: card)
            cardView.onTapLink = { [weak self] link in
                switch link {
                case .charts: self?.viewModel.didTapCharts()
                }
            }
            cardsStack.addArrangedSubview(cardView)
        }
        blocksTableView.reloadData()
        emptyView.isHidden = true
        setContentHidden(false)
        blocksTitleView.isHidden = viewModel.blocks.isEmpty
    }

    func bindStates() {
        viewModel.observableViewState.bind { [weak self] newState in
            guard let self else { return }

            switch newState {
            case .initial:
                break
            case .loading:
                loader.startLoading(on: view)
            case .loaded:
                loader.stopLoading()
                reloadContent()
            case .failed(let message):
                loader.stopLoading()
                setContentHidden(true)
                emptyView.text = message
                emptyView.isHidden = false
            case .message(let text):
                showToast(text: text)
            case .endRefreshing:
                containerStack.refreshControl?.endRefreshing()
            case .openBlock(let id):
                navigationController?.pushViewController(Assembly.setupBlockModule(id: id), animated: true)
            case .openRichList:
                navigationController?.pushViewController(Assembly.setupRichListModule(), animated: true)
            case .openCharts:
                navigationController?.pushViewController(Assembly.setupChartsModule(), animated: true)
            }
        }
    }
}

// MARK: - Actions
@objc private extension NetworkViewController {
    func refreshUI(_ sender: UIRefreshControl) {
        viewModel.refresh()
    }

    func richListDidTap() {
        viewModel.didTapRichList()
    }

    func chartsDidTap() {
        viewModel.didTapCharts()
    }
}

// MARK: - UITableViewDataSource
extension NetworkViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        viewModel.blocks.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: LatestBlockCell.identifier, for: indexPath) as? LatestBlockCell else {
            return UITableViewCell()
        }
        cell.configure(with: viewModel.blocks[indexPath.row])
        return cell
    }
}

// MARK: - UITableViewDelegate
extension NetworkViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        viewModel.didSelectBlock(at: indexPath.row)
    }
}
