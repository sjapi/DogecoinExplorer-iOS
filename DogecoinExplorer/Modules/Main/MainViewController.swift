//
//  MainViewController.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 14.04.2023.
//

import UIKit

final class MainViewController: UIViewController {
    private let viewModel: MainViewModel
    private let portfolioViewModel: PortfolioViewModel?
    
    // MARK: - UI Elements
    private lazy var searchBar: UISearchBar = {
        let bar = UISearchBar()
        bar.translatesAutoresizingMaskIntoConstraints = false
        bar.searchTextField.font = .dogeSans(style: .body)
        bar.searchTextField.adjustsFontForContentSizeCategory = true
        bar.searchTextField.backgroundColor = .clear
        bar.searchTextField.autocorrectionType = .no
        bar.searchTextField.autocapitalizationType = .none
        bar.searchTextField.spellCheckingType = .no
        bar.backgroundColor = R.Colors.elementBackground
        bar.placeholder = "Address, transaction or block"
        bar.searchTextField.keyboardType = .asciiCapable
        bar.backgroundImage = UIImage()
        bar.layer.cornerRadius = R.Layout.cornerRadius
        bar.delegate = self
        return bar
    }()
    
    private lazy var scanButton: UIButton = {
        var configuration = UIButton.Configuration.filled()
        configuration.image = UIImage(systemName: "qrcode.viewfinder")
        configuration.preferredSymbolConfigurationForImage = .init(textStyle: .title2)
        configuration.baseBackgroundColor = R.Colors.elementBackground
        configuration.baseForegroundColor = R.Colors.accent
        configuration.background.cornerRadius = R.Layout.cornerRadius
        let button = UIButton(configuration: configuration)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.accessibilityLabel = "Scan QR code"
        button.addTarget(self, action: #selector(scanButtonDidTap), for: .touchUpInside)
        return button
    }()
    
    private lazy var trackedAddressesTableView: UITableView = {
        let tableView = UITableView(frame: .zero, style: .grouped)
        tableView.register(TrackedAddressCell.self, forCellReuseIdentifier: TrackedAddressCell.identifier)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.showsVerticalScrollIndicator = false
        tableView.keyboardDismissMode = .onDrag
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        tableView.dataSource = self
        tableView.delegate = self
        return tableView
    }()
    
    private lazy var emptyView: EmptyView = {
        let view = EmptyView()
        view.text = "No tracked addresses yet"
        view.detail = "Search for an address, then tap Track address to follow its balance here."
        view.addButton(title: "Scan QR", systemImage: "qrcode.viewfinder", accessibilityLabel: "Scan QR code")
            .addTarget(self, action: #selector(scanButtonDidTap), for: .touchUpInside)
        view.addButton(title: "Paste", systemImage: "doc.on.clipboard", accessibilityLabel: "Paste an address")
            .addTarget(self, action: #selector(pasteButtonDidTap), for: .touchUpInside)
        return view
    }()
    
    /// What the Paste button reads; the system pasteboard unless a test says otherwise.
    var pasteboardText: () -> String? = { UIPasteboard.general.string }
    
    private let loader = LoaderView()
    
    private lazy var portfolioHeader = PortfolioHeaderContainer()
    
    // MARK: - Init
    init(viewModel: MainViewModel, portfolioViewModel: PortfolioViewModel? = nil) {
        self.viewModel = viewModel
        self.portfolioViewModel = portfolioViewModel
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("storyboards are incompatible with truth and beauty")
    }
    
    /// Shows an address a widget link points to.
    func openAddress(_ address: String) {
        viewModel.openAddress(address)
    }

    // MARK: - View Life Cycle
    override func viewDidLoad() {
        super.viewDidLoad()
        configureAppearance()
        configureUIElements()
        bindStates()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        viewModel.viewWillAppear()
        trackedAddressesTableView.reloadData()
        portfolioViewModel?.refresh()
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        trackedAddressesTableView.fitTableHeaderView()
    }
    
    // MARK: - Event Handling
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesBegan(touches, with: event)
        view.endEditing(true)
    }
}

// MARK: - Private Methods
private extension MainViewController {
    func configureAppearance() {
        navigationItem.title = "Dogeexplorer"
        view.backgroundColor = R.Colors.background
        navigationItem.backButtonDisplayMode = .minimal
        
        navigationController?.navigationBar.prefersLargeTitles = false
        navigationController?.navigationBar.titleTextAttributes = [
            .font: UIFont.dogeSans(style: .body)
        ]
    }
    
    func configureUIElements() {
        [searchBar, scanButton, trackedAddressesTableView].forEach {
            view.addSubview($0)
        }
        
        NSLayoutConstraint.activate([
            searchBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            searchBar.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: R.Spacing.small),
            searchBar.trailingAnchor.constraint(equalTo: scanButton.leadingAnchor, constant: -R.Spacing.small),
            searchBar.heightAnchor.constraint(equalToConstant: 55),
            
            scanButton.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -R.Spacing.small),
            scanButton.topAnchor.constraint(equalTo: searchBar.topAnchor),
            scanButton.heightAnchor.constraint(equalTo: searchBar.heightAnchor),
            scanButton.widthAnchor.constraint(equalTo: scanButton.heightAnchor),
            
            trackedAddressesTableView.topAnchor.constraint(equalTo: searchBar.bottomAnchor, constant: R.Spacing.small),
            trackedAddressesTableView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            trackedAddressesTableView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            trackedAddressesTableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }
    
    func bindStates() {
        viewModel.observableViewState.bind { [weak self] newState in
            guard let self else { return }
            
            switch newState {
            case .initial:
                break
            case .emptyList:
                showEmptyView()
            case .filledList:
                hideEmptyView()
            case .startLoader:
                self.view.isUserInteractionEnabled = false
                loader.startLoading(on: self.view)
            case .finishLoader:
                self.view.isUserInteractionEnabled = true
                loader.stopLoading()
            case .message(let text):
                self.showToast(text: text)
            case .push(let model):
                searchBar.text = nil
                let addressInfoVC = Assembly.setupAddressInfoModule(model: model)
                navigationController?.pushViewController(addressInfoVC, animated: true)
            case .pushTransaction(let model):
                searchBar.text = nil
                navigationController?.pushViewController(Assembly.setupTransactionInfoModule(model: model), animated: true)
            case .pushBlock(let model):
                searchBar.text = nil
                navigationController?.pushViewController(Assembly.setupBlockModule(block: model), animated: true)
            }
        }
        
        portfolioViewModel?.observableViewState.bind { [weak self] state in
            self?.showPortfolio(state)
        }
    }
    
    func showPortfolio(_ state: PortfolioViewState) {
        if case .hidden = state {
            trackedAddressesTableView.tableHeaderView = nil
            return
        }
        portfolioHeader.portfolioView.configure(state)
        trackedAddressesTableView.tableHeaderView = portfolioHeader
        view.setNeedsLayout()
        // the balances of the rows came with the total
        trackedAddressesTableView.reloadRows(at: trackedAddressesTableView.indexPathsForVisibleRows ?? [], with: .none)
    }
    
    func showEmptyView() {
        trackedAddressesTableView.isHidden = true
        // shown already: every viewWillAppear says the list is empty again
        guard emptyView.superview == nil else { return }
        
        emptyView.alpha = 0
        emptyView.transform = .init(scaleX: 0.8, y: 0.8)
        emptyView.translatesAutoresizingMaskIntoConstraints = false
        
        view.addSubview(emptyView)
        // in the middle of what is under the search field, and never over it with large text
        let centered = emptyView.centerYAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerYAnchor)
        centered.priority = .defaultHigh
        NSLayoutConstraint.activate([
            centered,
            emptyView.topAnchor.constraint(greaterThanOrEqualTo: searchBar.bottomAnchor, constant: R.Spacing.small),
            emptyView.bottomAnchor.constraint(lessThanOrEqualTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -R.Spacing.small),
            emptyView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: R.Spacing.medium),
            emptyView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -R.Spacing.medium)
        ])
        
        UIView.animate(withDuration: 0.3) {
            self.emptyView.alpha = 1
            self.emptyView.transform = .identity
        }
    }
    
    func hideEmptyView() {
        trackedAddressesTableView.isHidden = false
        emptyView.removeFromSuperview()
    }
}

// MARK: - UISearchBarDelegate
extension MainViewController: UISearchBarDelegate {
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder()
        viewModel.didTapSearchButton(text: searchBar.text)
    }
}

// MARK: - UITableViewDataSource
extension MainViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return viewModel.trackedAddresses.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: TrackedAddressCell.identifier, for: indexPath) as? TrackedAddressCell else {
            return UITableViewCell()
        }
        let (address, name) = viewModel.trackedAddresses[indexPath.row]
        cell.configure(address: address, name: name, balance: portfolioViewModel?.balance(at: indexPath.row))
        return cell
    }
    
    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        return TitleView(title: "Tracked addresses", height: 55, inset: R.Spacing.small + R.Spacing.medium)
    }
    
    func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        let deleteAction = UIContextualAction(style: .destructive, title: nil) { [weak self] _, _, completion in
            guard let self else { return }
            guard viewModel.deleteAddress(at: indexPath) else {
                completion(false)
                return
            }
            tableView.deleteRows(at: [indexPath], with: .right)
            self.portfolioViewModel?.refresh()
            completion(true)
        }
        deleteAction.image = UIImage(named: "delete")
        deleteAction.image?.accessibilityLabel = "Delete"
        deleteAction.accessibilityLabel = "Delete"
        deleteAction.backgroundColor = R.Colors.background
        
        let renameAction = UIContextualAction(style: .normal, title: nil) { [weak self] _, _, completion in
            guard let self else { return }
            let oldName = viewModel.trackedAddresses[indexPath.row].name
            self.presentTextFieldAlert(
                title: "Enter a new name",
                placeHolder: "New name",
                textFieldText: oldName) { [weak self, weak tableView] text in
                self?.viewModel.renameAddress(at: indexPath, newName: text)
                tableView?.reloadData()
            }
            completion(true)
        }
        renameAction.image = UIImage(named: "rename")
        renameAction.image?.accessibilityLabel = "Rename"
        renameAction.accessibilityLabel = "Rename"
        renameAction.backgroundColor = R.Colors.background
        
        return UISwipeActionsConfiguration(actions: [deleteAction, renameAction])
    }
}

// MARK: - UITableViewDelegate
extension MainViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        viewModel.didSelectAddress(at: indexPath)
    }
}

/// The portfolio card with the list's side margins, as the table's header.
private final class PortfolioHeaderContainer: UIView {
    let portfolioView = PortfolioView()

    init() {
        super.init(frame: .zero)
        portfolioView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(portfolioView)
        NSLayoutConstraint.activate([
            portfolioView.topAnchor.constraint(equalTo: topAnchor, constant: R.Spacing.small),
            portfolioView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: R.Spacing.small),
            portfolioView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -R.Spacing.small),
            portfolioView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("storyboards are incompatible with truth and beauty")
    }
}

// MARK: - QR scanner and paste
@objc private extension MainViewController {
    func scanButtonDidTap() {
        let scanner = Assembly.setupQRScannerModule { [weak self] address in
            guard let self else { return }
            searchBar.text = address
            viewModel.didTapSearchButton(text: address)
        }
        present(scanner, animated: true)
    }
    
    func pasteButtonDidTap() {
        let text = pasteboardText()
        if let trimmed = text?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty {
            searchBar.text = trimmed
        }
        viewModel.didTapPaste(text: text)
    }
}
