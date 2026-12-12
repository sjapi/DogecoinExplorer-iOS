//
//  BlockViewController.swift
//  DogecoinExplorer
//

import UIKit

final class BlockViewController: UIViewController {
    let viewModel: BlockViewModel

    private enum Section: Int, CaseIterable {
        case cards, neighbours, transactions
    }

    private static let cardCellIdentifier = "block.card.cell.identifier"
    private static let neighboursCellIdentifier = "block.neighbours.cell.identifier"

    // MARK: - UI Elements
    private(set) lazy var tableView: UITableView = {
        // grouped: the transactions header and the Load more footer scroll with the rows
        let tableView = UITableView(frame: .zero, style: .grouped)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: Self.cardCellIdentifier)
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: Self.neighboursCellIdentifier)
        tableView.register(BlockTransactionCell.self, forCellReuseIdentifier: BlockTransactionCell.identifier)
        tableView.backgroundColor = .clear
        tableView.showsVerticalScrollIndicator = false
        tableView.separatorStyle = .none
        tableView.sectionHeaderTopPadding = 0
        // a card row stacks its value under its title when large text does not fit: its cell grows
        tableView.selfSizingInvalidation = .enabledIncludingConstraints
        tableView.isHidden = true
        tableView.dataSource = self
        tableView.delegate = self
        return tableView
    }()

    private lazy var previousButton = makeNeighbourButton(title: "Previous", systemImage: "chevron.left",
                                                          placement: .leading, action: #selector(previousDidTap))

    private lazy var nextButton = makeNeighbourButton(title: "Next", systemImage: "chevron.right",
                                                      placement: .trailing, action: #selector(nextDidTap))

    private lazy var neighboursStack: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [previousButton, nextButton])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.distribution = .fillEqually
        stack.spacing = R.Spacing.small
        return stack
    }()

    private let loadMoreButton = LoaderButton()

    private lazy var footerView: UIView = {
        let view = UIView()
        loadMoreButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(loadMoreButton)
        NSLayoutConstraint.activate([
            loadMoreButton.topAnchor.constraint(equalTo: view.topAnchor, constant: R.Spacing.small),
            loadMoreButton.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            loadMoreButton.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            loadMoreButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -R.Spacing.small)
        ])
        return view
    }()

    private let emptyView = EmptyView()

    private let retryButton = LoaderButton(title: "Try again")

    private lazy var failureStack: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [emptyView, retryButton])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = R.Spacing.medium
        stack.isHidden = true
        return stack
    }()

    private let loader = LoaderView()

    // MARK: - Init
    init(viewModel: BlockViewModel) {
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
        configureLayout()
        bindStates()
        viewModel.viewDidLoad()
    }
}

// MARK: - Private Methods
private extension BlockViewController {
    func configureLayout() {
        loadMoreButton.addTarget(self, action: #selector(loadMoreDidTap), for: .touchUpInside)
        retryButton.addTarget(self, action: #selector(retryDidTap), for: .touchUpInside)

        [tableView, failureStack].forEach { view.addSubview($0) }
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: R.Spacing.small),
            tableView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -R.Spacing.small),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            failureStack.centerYAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerYAnchor),
            failureStack.topAnchor.constraint(greaterThanOrEqualTo: view.safeAreaLayoutGuide.topAnchor),
            failureStack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: R.Spacing.small),
            failureStack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -R.Spacing.small),
            emptyView.heightAnchor.constraint(lessThanOrEqualToConstant: 200)
        ])
    }

    func makeNeighbourButton(title: String, systemImage: String, placement: NSDirectionalRectEdge,
                             action: Selector) -> UIButton {
        var configuration = UIButton.Configuration.filled()
        configuration.baseBackgroundColor = R.Colors.elementBackground
        configuration.baseForegroundColor = .white
        configuration.background.cornerRadius = R.Layout.cornerRadius
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 16, leading: 12, bottom: 16, trailing: 12)
        configuration.image = UIImage(systemName: systemImage)
        configuration.preferredSymbolConfigurationForImage = .init(textStyle: .footnote)
        configuration.imagePlacement = placement
        configuration.imagePadding = 6
        configuration.title = title
        configuration.titleLineBreakMode = .byWordWrapping
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = .dogeSans(style: .body)
            return outgoing
        }
        let button = UIButton(configuration: configuration)
        button.accessibilityLabel = "\(title) block"
        button.addTarget(self, action: action, for: .touchUpInside)
        return button
    }

    func bindStates() {
        viewModel.observableViewState.bind { [weak self] newState in
            guard let self else { return }

            switch newState {
            case .initial:
                break
            case .loading:
                failureStack.isHidden = true
                tableView.isHidden = true
                loader.startLoading(on: view)
            case .loaded:
                loader.stopLoading()
                navigationItem.title = viewModel.title
                failureStack.isHidden = true
                tableView.isHidden = false
                previousButton.isEnabled = viewModel.hasPreviousBlock
                nextButton.isEnabled = viewModel.hasNextBlock
                tableView.reloadData()
            case .failed(let message):
                loader.stopLoading()
                tableView.isHidden = true
                emptyView.text = message
                failureStack.isHidden = false
            case .transactionsAppended:
                tableView.reloadData()
            case .message(let text):
                showToast(text: text)
            case .startLoader:
                view.isUserInteractionEnabled = false
                loader.startLoading(on: view)
            case .finishLoader:
                view.isUserInteractionEnabled = true
                loader.stopLoading()
            case .openTransaction(let model):
                navigationController?.pushViewController(Assembly.setupTransactionInfoModule(model: model), animated: true)
            case .openBlock(let id):
                navigationController?.pushViewController(Assembly.setupBlockModule(id: id), animated: true)
            }
        }
    }

    /// Puts `content` in a clear cell with some space under it.
    func host(_ content: UIView, in cell: UITableViewCell) {
        cell.backgroundColor = .clear
        cell.selectionStyle = .none
        cell.contentView.subviews.forEach { $0.removeFromSuperview() }
        content.translatesAutoresizingMaskIntoConstraints = false
        cell.contentView.addSubview(content)
        NSLayoutConstraint.activate([
            content.topAnchor.constraint(equalTo: cell.contentView.topAnchor),
            content.leadingAnchor.constraint(equalTo: cell.contentView.leadingAnchor),
            content.trailingAnchor.constraint(equalTo: cell.contentView.trailingAnchor),
            content.bottomAnchor.constraint(equalTo: cell.contentView.bottomAnchor, constant: -R.Spacing.small)
        ])
    }
}

// MARK: - Actions
@objc private extension BlockViewController {
    func loadMoreDidTap() {
        viewModel.loadMoreTransactions()
    }

    func retryDidTap() {
        viewModel.retry()
    }

    func previousDidTap() {
        viewModel.didTapPreviousBlock()
    }

    func nextDidTap() {
        viewModel.didTapNextBlock()
    }
}

// MARK: - UITableViewDataSource
extension BlockViewController: UITableViewDataSource {
    func numberOfSections(in tableView: UITableView) -> Int {
        Section.allCases.count
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch Section(rawValue: section) {
        case .cards: return viewModel.cards.count
        case .neighbours: return viewModel.cards.isEmpty ? 0 : 1
        case .transactions: return viewModel.transactions.count
        case nil: return 0
        }
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        switch Section(rawValue: indexPath.section) {
        case .cards:
            let cell = tableView.dequeueReusableCell(withIdentifier: Self.cardCellIdentifier, for: indexPath)
            let cardView = NetworkCardView()
            cardView.configure(with: viewModel.cards[indexPath.row])
            host(cardView, in: cell)
            return cell
        case .neighbours:
            let cell = tableView.dequeueReusableCell(withIdentifier: Self.neighboursCellIdentifier, for: indexPath)
            if neighboursStack.superview !== cell.contentView {
                host(neighboursStack, in: cell)
            }
            return cell
        case .transactions:
            guard let cell = tableView.dequeueReusableCell(withIdentifier: BlockTransactionCell.identifier,
                                                           for: indexPath) as? BlockTransactionCell else {
                return UITableViewCell()
            }
            cell.configure(with: viewModel.transactions[indexPath.row])
            return cell
        case nil:
            return UITableViewCell()
        }
    }
}

// MARK: - UITableViewDelegate
extension BlockViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard Section(rawValue: indexPath.section) == .transactions else { return }
        viewModel.didSelectTransaction(at: indexPath.row)
    }

    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        guard Section(rawValue: section) == .transactions, !viewModel.transactions.isEmpty else { return nil }
        return TitleView(title: viewModel.transactionsTitle, height: 20)
    }

    func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        Section(rawValue: section) == .transactions && !viewModel.transactions.isEmpty ? UITableView.automaticDimension : .leastNonzeroMagnitude
    }

    func tableView(_ tableView: UITableView, viewForFooterInSection section: Int) -> UIView? {
        guard Section(rawValue: section) == .transactions, viewModel.hasMoreTransactions else { return nil }
        return footerView
    }

    func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat {
        Section(rawValue: section) == .transactions && viewModel.hasMoreTransactions ? UITableView.automaticDimension : .leastNonzeroMagnitude
    }
}
