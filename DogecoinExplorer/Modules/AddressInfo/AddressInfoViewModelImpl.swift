//
//  AddressInfoViewModelImpl.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 14.04.2023.
//

import Foundation

final class AddressInfoViewModelImpl: AddressInfoViewModel {
    /// Transactions on one page of the API.
    private static let pageSize = 10

    private let networkManager: NetworkManager
    private let storageManager: StorageManager
    private let priceService: PriceService?
    private var priceUSD: Decimal?

    // MARK: - Address Info
    private var addressInfoModel: AddressInfoModel
    private var cellViewModels: [TransactionCellViewModel] = []
    /// Indices of `cellViewModels` the filter lets through.
    private var visibleRows: [Int] = []
    private(set) var selectedFilter: TransactionFilter = .all
    private var knownHashes: Set<String> = []
    private var nextPage = 2
    private(set) var allTransactionsLoaded = false

    private var loadTask: Task<Void, Never>?
    private var refreshTask: Task<Void, Never>?
    /// Cancels the requests when the screen is closed and the view model freed.
    private let tasks = TaskBag()

    // MARK: - Init
    init(
        networkManager: NetworkManager,
        storageManager: StorageManager,
        model: AddressInfoModel,
        priceService: PriceService? = nil
    ) {
        self.networkManager = networkManager
        self.storageManager = storageManager
        self.priceService = priceService
        self.addressInfoModel = model
        resetTransactions(to: model)
    }

    // MARK: - Protocol Methods & Properties
    var observableViewState: Observable<AddressInfoViewState> = .init(value: .initial)

    func viewDidLoad() {
        if let name = storageManager.getName(for: address) {
            observableViewState.value = .becomeTracked(name: name)
        } else {
            observableViewState.value = .becomeUntracked
        }

        if allTransactionsLoaded {
            observableViewState.value = .allTransactionsLoaded
        }
        loadPrice()
    }

    var address: String {
        return addressInfoModel.address
    }

    var formattedBalance: String {
        return "\(addressInfoModel.summary.balance)".formatNumberString()
    }

    var formattedBalanceUSD: String? {
        priceUSD.map { "≈ " + FiatFormatter.usd(doge: addressInfoModel.summary.balance, price: $0) }
    }

    var balanceHistory: BalanceHistory {
        BalanceHistory(
            balance: addressInfoModel.summary.balance,
            changes: addressInfoModel.loadedTransactions.map {
                BalanceHistory.Change(time: $0.transaction.time, amount: $0.balanceChange(for: address))
            },
            totalTransactions: addressInfoModel.summary.txsTotal,
            isComplete: allTransactionsLoaded,
            now: Int(Date().timeIntervalSince1970)
        )
    }

    var totalTransactionsCount: String {
        return "\(addressInfoModel.summary.txsTotal)"
    }

    var isTracked: Bool {
        return storageManager.getName(for: address) != nil
    }

    func startTracking(name: String?) {
        guard var name else { return }
        if name.isEmpty {
            name = "No name"
        }

        do {
            try storageManager.addNewAddress(address: address, name: name)
        } catch {
            observableViewState.value = .message(text: "Could not save the change")
            return
        }
        observableViewState.value = .becomeTracked(name: name)
        observableViewState.value = .message(text: "The address was successfully added to the tracked")
    }

    func rename(newName: String?) {
        guard let newName, !newName.isEmpty else { return }
        do {
            try storageManager.renameAddress(address, newName: newName)
        } catch {
            observableViewState.value = .message(text: "Could not save the change")
            return
        }
        observableViewState.value = .becomeTracked(name: newName)
        observableViewState.value = .message(text: "The address was successfully renamed")
    }

    var numberOfLoadedTransactions: Int {
        return visibleRows.count
    }

    func getViewModelForTransaction(at indexPath: IndexPath) -> TransactionCellViewModel {
        return cellViewModels[visibleRows[indexPath.row]]
    }

    func loadMoreTransactions() {
        // one page at a time; a tap while it loads does nothing
        guard loadTask == nil, refreshTask == nil, !allTransactionsLoaded else { return }

        observableViewState.value = .startLoadTransactions

        let page = nextPage
        loadTask = Task { [weak self, networkManager, address] in
            let result: Result<AddressInfoModel, Error>
            do {
                result = .success(try await networkManager.loadAddressInfo(for: address, page: page))
            } catch {
                result = .failure(error)
            }
            guard let self, !Task.isCancelled else { return }
            self.loadTask = nil
            self.finishLoading(page: page, result: result)
        }
        tasks.add(loadTask!)
    }

    func refresh() {
        guard refreshTask == nil else { return }
        if let loadTask {
            loadTask.cancel()
            self.loadTask = nil
            observableViewState.value = .finishLoadTransactions
        }

        refreshTask = Task { [weak self, networkManager, address] in
            let result: Result<AddressInfoModel, Error>
            do {
                result = .success(try await networkManager.loadAddressInfo(for: address))
            } catch {
                result = .failure(error)
            }
            guard let self, !Task.isCancelled else { return }
            self.refreshTask = nil
            switch result {
            case .success(let model):
                self.addressInfoModel = model
                self.resetTransactions(to: model)
                self.observableViewState.value = .refreshed
            case .failure(let error):
                self.observableViewState.value = .message(text: Self.text(for: error))
            }
            self.observableViewState.value = .endRefreshing
        }
        tasks.add(refreshTask!)
    }

    func deleteTracking() {
        do {
            try storageManager.deleteAddress(address)
        } catch {
            observableViewState.value = .message(text: "Could not save the change")
            return
        }
        observableViewState.value = .becomeUntracked
        observableViewState.value = .message(text: "The address was successfully deleted")
    }

    func selectFilter(_ filter: TransactionFilter) {
        selectedFilter = filter
        updateVisibleRows()
        observableViewState.value = .filtered
    }

    var transactionsTitle: String {
        if !visibleRows.isEmpty { return "Transactions" }
        return addressInfoModel.loadedTransactions.isEmpty ? TransactionFilter.all.emptyTitle : selectedFilter.emptyTitle
    }

    func didSelectTransaction(at indexPath: IndexPath) {
        let selectedTransaction = addressInfoModel.loadedTransactions[visibleRows[indexPath.row]]
        observableViewState.value = .push(model: selectedTransaction)
    }
}

// MARK: - Private Methods & Properties
private extension AddressInfoViewModelImpl {
    func loadPrice() {
        guard let priceService else { return }
        let task = Task { [weak self] in
            guard let price = try? await priceService.priceUSD(), let self, !Task.isCancelled else { return }
            self.priceUSD = price
            self.observableViewState.value = .priceLoaded
        }
        tasks.add(task)
    }

    static func text(for error: Error) -> String {
        (error as? NetworkError)?.description ?? "Something went wrong :/"
    }

    /// Starts over from the first page of `model`.
    func resetTransactions(to model: AddressInfoModel) {
        knownHashes = []
        addressInfoModel.loadedTransactions = []
        nextPage = 2
        allTransactionsLoaded = false
        append(page: model.loadedTransactions)
    }

    func finishLoading(page: Int, result: Result<AddressInfoModel, Error>) {
        defer {
            observableViewState.value = .finishLoadTransactions
        }
        switch result {
        case .success(let model):
            nextPage = page + 1
            append(page: model.loadedTransactions)
            // past the last page the API answers the last page again
            if model.page < page {
                allTransactionsLoaded = true
            }
            if allTransactionsLoaded {
                observableViewState.value = .allTransactionsLoaded
                observableViewState.value = .message(text: "All transactions are loaded")
            }
        case .failure(let error):
            observableViewState.value = .message(text: Self.text(for: error))
        }
    }

    /// Adds the transactions not shown yet: when new ones arrive, the pages shift and repeat a few.
    func append(page transactions: [TransactionInfoModel]) {
        let fresh = transactions.filter { transaction in
            guard let hash = transaction.transaction.hash else { return true }
            return knownHashes.insert(hash).inserted
        }
        addressInfoModel.loadedTransactions.append(contentsOf: fresh)
        sortLoadedTransactions()
        cellViewModels = addressInfoModel.loadedTransactions.map(makeCellViewModel)
        updateVisibleRows()

        // a short page is the last one; the count is only a hint, it can lag behind the pages
        if transactions.count < Self.pageSize
            || addressInfoModel.loadedTransactions.count >= addressInfoModel.summary.txsTotal {
            allTransactionsLoaded = true
        }
    }

    /// Newest first; unconfirmed transactions have no time yet and are the newest.
    func sortLoadedTransactions() {
        addressInfoModel.loadedTransactions.sort { lhs, rhs in
            let lhsTime = lhs.transaction.time ?? .max
            let rhsTime = rhs.transaction.time ?? .max
            if lhsTime != rhsTime {
                return lhsTime > rhsTime
            }
            return (lhs.transaction.hash ?? "") < (rhs.transaction.hash ?? "")
        }
    }

    func makeCellViewModel(for model: TransactionInfoModel) -> TransactionCellViewModel {
        let transaction = model.transaction
        let date = transaction.time?.formatUnixTime(style: .shorten) ?? "Unconfirmed"
        let hash = transaction.hash?.shorten(prefix: 6, suffix: 6) ?? "hash"
        let change = model.balanceChange(for: address)
        let amount = "\(change.magnitude)".formatNumberString()

        let badge = model.confirmationStatus.badge

        if change >= 0 {
            return .init(style: .received, value: "+\(amount)", date: date, hash: hash, badge: badge)
        } else {
            return .init(style: .sent, value: "-\(amount)", date: date, hash: hash, badge: badge)
        }
    }

    func updateVisibleRows() {
        visibleRows = addressInfoModel.loadedTransactions.indices.filter {
            selectedFilter.matches(addressInfoModel.loadedTransactions[$0], address: address)
        }
    }
}
