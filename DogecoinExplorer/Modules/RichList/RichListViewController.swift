//
//  RichListViewController.swift
//  DogecoinExplorer
//

import UIKit

final class RichListViewController: UIViewController {
    let viewModel: RichListViewModel

    // MARK: - UI Elements
    private(set) lazy var tableView: UITableView = {
        let tableView = UITableView(frame: .zero, style: .grouped)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.register(RichListCell.self, forCellReuseIdentifier: RichListCell.identifier)
        tableView.backgroundColor = .clear
        tableView.showsVerticalScrollIndicator = false
        tableView.separatorStyle = .none
        tableView.sectionHeaderTopPadding = 0
        tableView.isHidden = true
        tableView.dataSource = self
        tableView.delegate = self
        return tableView
    }()

    private let loadMoreButton = LoaderButton()

    /// Holds the button with some space above it.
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

    private let loader = LoaderView()

    // MARK: - Init
    init(viewModel: RichListViewModel) {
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
private extension RichListViewController {
    func configureLayout() {
        loadMoreButton.addTarget(self, action: #selector(loadMoreDidTap), for: .touchUpInside)
        emptyView.isHidden = true

        [tableView, emptyView].forEach { view.addSubview($0) }
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: R.Spacing.small),
            tableView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -R.Spacing.small),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            emptyView.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            emptyView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: R.Spacing.small),
            emptyView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -R.Spacing.small),
            emptyView.heightAnchor.constraint(equalToConstant: 200)
        ])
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
                emptyView.isHidden = true
                tableView.isHidden = false
                tableView.reloadData()
            case .failed(let message):
                loader.stopLoading()
                tableView.isHidden = true
                emptyView.text = message
                emptyView.isHidden = false
            case .startLoadMore:
                loadMoreButton.startLoading()
            case .finishLoadMore:
                loadMoreButton.stopLoading()
                tableView.reloadData()
            case .allRowsLoaded:
                tableView.reloadData()
            case .message(let text):
                showToast(text: text)
            case .startLoader:
                view.isUserInteractionEnabled = false
                loader.startLoading(on: view)
            case .finishLoader:
                view.isUserInteractionEnabled = true
                loader.stopLoading()
            case .push(let model):
                navigationController?.pushViewController(Assembly.setupAddressInfoModule(model: model), animated: true)
            }
        }
    }
}

// MARK: - Actions
@objc private extension RichListViewController {
    func loadMoreDidTap() {
        viewModel.loadMore()
    }
}

// MARK: - UITableViewDataSource
extension RichListViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        viewModel.rows.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: RichListCell.identifier, for: indexPath) as? RichListCell else {
            return UITableViewCell()
        }
        cell.configure(with: viewModel.rows[indexPath.row])
        return cell
    }
}

// MARK: - UITableViewDelegate
extension RichListViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        viewModel.didSelectRow(at: indexPath.row)
    }

    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        guard !viewModel.subtitle.isEmpty else { return nil }
        return TitleView(title: viewModel.subtitle, height: 20, style: .caption)
    }

    func tableView(_ tableView: UITableView, viewForFooterInSection section: Int) -> UIView? {
        viewModel.allRowsLoaded || viewModel.rows.isEmpty ? nil : footerView
    }
}
