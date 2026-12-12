//
//  AddressInfoViewController.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 14.04.2023.
//

import UIKit

final class AddressInfoViewController: UIViewController {
    private let viewModel: AddressInfoViewModel
    
    // MARK: - UI Elements
    private lazy var renameButton: UIBarButtonItem = UIBarButtonItem(
        image: .init(systemName: "square.and.pencil"),
        style: .plain,
        target: self,
        action: #selector(renameButtonDidTap)
    )
    
    private lazy var qrButton: UIBarButtonItem = {
        let item = UIBarButtonItem(image: UIImage(systemName: "qrcode"), style: .plain, target: self, action: #selector(qrButtonDidTap))
        item.accessibilityLabel = "Show QR code"
        return item
    }()
    
    private let containerStack: ScrollableStackView = {
        let stack = ScrollableStackView()
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.showsVerticalScrollIndicator = false
        stack.axis = .vertical
        stack.spacing = 10
        stack.delaysContentTouches = false
        return stack
    }()
    
    private let addressInformationView = InformationCardView()
    
    private let balanceChartView = BalanceChartCardView()
    
    private let trackingStateButton = TrackingStateButton()
    
    /// Keeps the pill at the leading edge instead of stretching it across the screen.
    private lazy var trackingRow: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [trackingStateButton, UIView()])
        stack.alignment = .center
        return stack
    }()
    
    private let filterControl = TransactionFilterControl()
    
    private lazy var transactionsTableView: SelfSizedTableView = {
        let tableView = SelfSizedTableView()
        tableView.register(TransactionCell.self, forCellReuseIdentifier: TransactionCell.identifier)
        tableView.showsVerticalScrollIndicator = false
        tableView.isScrollEnabled = false
        tableView.separatorStyle = .none
        tableView.dataSource = self
        tableView.delegate = self
        return tableView
    }()
    
    private let loadTransactionButton = LoaderButton()
    
    // MARK: - Init
    init(viewModel: AddressInfoViewModel) {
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
        configureScrollableStack()
        bindStates()
        
        viewModel.viewDidLoad()
    }
}

// MARK: - Private Methods
private extension AddressInfoViewController {
    func configureAppearance() {
        title = "Address"
        view.backgroundColor = R.Colors.background
        navigationItem.backButtonDisplayMode = .minimal
        
        addressInformationView.address = viewModel.address
        addressInformationView.balance = viewModel.formattedBalance
        addressInformationView.transactionsCount = viewModel.totalTransactionsCount
        
        addressInformationView.copyAddressButton.addTarget(self, action: #selector(copyAddressDidTap), for: .touchUpInside)
        trackingStateButton.addTarget(self, action: #selector(trackingButtonDidTap), for: .touchUpInside)
        loadTransactionButton.addTarget(self, action: #selector(loadTransactionsButtonDidTap), for: .touchUpInside)
    }
    
    func configureScrollableStack() {
        let refresh = UIRefreshControl()
        refresh.addTarget(self, action: #selector(refreshUI), for: .valueChanged)
        containerStack.refreshControl = refresh
        
        view.addSubview(containerStack)
        NSLayoutConstraint.activate([
            containerStack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            containerStack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 10),
            containerStack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -10),
            containerStack.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        
        [addressInformationView, trackingRow, balanceChartView, transactionsTableView, loadTransactionButton].forEach {
            containerStack.addArrangedSubview($0)
        }
        addChild(balanceChartView.hostingController)
        balanceChartView.hostingController.didMove(toParent: self)
        balanceChartView.configure(history: viewModel.balanceHistory)
        configureFilterControl()
    }
    
    func configureFilterControl() {
        containerStack.insertArrangedSubview(filterControl, above: transactionsTableView)
        filterControl.selectedFilter = viewModel.selectedFilter
        filterControl.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            viewModel.selectFilter(filterControl.selectedFilter)
        }, for: .valueChanged)
    }
    
    func bindStates() {
        viewModel.observableViewState.bind { [weak self] newState in
            guard let self else { return }
            
            switch newState {
            case .initial:
                break
            case .becomeTracked(let name):
                self.title = name
                self.trackingStateButton.isTracked = true
                self.navigationItem.rightBarButtonItems = [qrButton, renameButton]
            case .becomeUntracked:
                self.title = "Address"
                self.trackingStateButton.isTracked = false
                navigationItem.rightBarButtonItems = [qrButton]
            case .startLoadTransactions:
                self.loadTransactionButton.startLoading()
            case .finishLoadTransactions:
                self.transactionsTableView.reloadData()
                self.loadTransactionButton.stopLoading()
                self.balanceChartView.configure(history: viewModel.balanceHistory)
            case .allTransactionsLoaded:
                self.loadTransactionButton.isHidden = true
            case .refreshed:
                self.addressInformationView.balance = viewModel.formattedBalance
                self.addressInformationView.balanceUSD = viewModel.formattedBalanceUSD
                self.addressInformationView.transactionsCount = viewModel.totalTransactionsCount
                self.loadTransactionButton.isHidden = viewModel.allTransactionsLoaded
                self.transactionsTableView.reloadData()
                self.balanceChartView.configure(history: viewModel.balanceHistory)
            case .priceLoaded:
                self.addressInformationView.balanceUSD = viewModel.formattedBalanceUSD
            case .filtered:
                self.transactionsTableView.reloadData()
            case .endRefreshing:
                self.containerStack.refreshControl?.endRefreshing()
            case .message(let text):
                self.showToast(text: text)
            case .push(let model):
                let transactionInfoVC = Assembly.setupTransactionInfoModule(model: model, viewedAddress: viewModel.address)
                self.navigationController?.pushViewController(transactionInfoVC, animated: true)
            }
        }
    }
}

// MARK: - Stop tracking
extension AddressInfoViewController {
    /// Asks before the address and its name are dropped: one tap is easy to make by mistake.
    func makeStopTrackingAlert() -> UIAlertController {
        let name = title ?? "The address"
        let alert = UIAlertController(
            title: "Stop tracking?",
            message: "“\(name)” (\(viewModel.address.shortAddress)) and its name will be removed from your tracked addresses.",
            preferredStyle: .alert
        )
        alert.addAction(.init(title: "Cancel", style: .cancel))
        alert.addAction(.init(title: "Stop tracking", style: .destructive) { [weak self] _ in
            self?.stopTracking()
        })
        return alert
    }
    
    func stopTracking() {
        viewModel.deleteTracking()
    }
}

// MARK: - Actions
@objc private extension AddressInfoViewController {
    func refreshUI(_ sender: UIRefreshControl) {
        viewModel.refresh()
    }
    
    func trackingButtonDidTap() {
        if viewModel.isTracked {
            present(makeStopTrackingAlert(), animated: true)
        } else {
            presentTextFieldAlert(title: "Add name to the address", placeHolder: "Enter name") { [weak self] text in
                self?.viewModel.startTracking(name: text)
            }
        }
    }
    
    func copyAddressDidTap() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        UIPasteboard.general.string = viewModel.address
        showToast(text: "The address was copied")
    }
    
    func loadTransactionsButtonDidTap() {
        viewModel.loadMoreTransactions()
    }
    
    func qrButtonDidTap() {
        present(Assembly.setupAddressQRModule(address: viewModel.address), animated: true)
    }
    
    func renameButtonDidTap() {
        presentTextFieldAlert(title: "Enter a new name", placeHolder: "New name", textFieldText: title) { [weak self] text in
            self?.viewModel.rename(newName: text)
        }
    }
}

// MARK: - UITableViewDataSource
extension AddressInfoViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return viewModel.numberOfLoadedTransactions
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: TransactionCell.identifier, for: indexPath) as? TransactionCell else {
            return UITableViewCell()
        }
        let transactionCellViewModel = viewModel.getViewModelForTransaction(at: indexPath)
        cell.configure(viewModel: transactionCellViewModel)
        return cell
    }
}

// MARK: - UITableViewDelegate
extension AddressInfoViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        viewModel.didSelectTransaction(at: indexPath)
    }
    
    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        let title = viewModel.transactionsTitle
        return TitleView(title: title, height: 20)
    }
}


