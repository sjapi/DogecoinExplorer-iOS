//
//  NetworkViewModelImpl.swift
//  DogecoinExplorer
//

import Foundation

final class NetworkViewModelImpl: NetworkViewModel {
    /// The API caches these answers for 2 to 30 seconds: refreshing every 30 seconds is fresh and costs 5 of the 120
    /// requests a minute.
    static let defaultRefreshInterval: Duration = .seconds(30)

    private let networkManager: NetworkManager
    private let refreshInterval: Duration
    private let now: () -> Date

    // MARK: - Loaded Data
    private var status: NetworkStatusModel?
    private var fees: FeesModel?
    private var supply: SupplyModel?
    private var latestBlocks: [BlockSummaryModel] = []
    /// Pool names by payout address.
    private var poolNames: [String: String] = [:]
    /// Addresses already looked up, with a name or without.
    private var lookedUpMiners: Set<String> = []

    private var isLoading = false
    /// A pull to refresh waits for the load in progress, then ends.
    private var refreshControlIsWaiting = false
    private var autoRefreshTask: Task<Void, Never>?
    /// Cancels the requests when the view model is freed.
    private let tasks = TaskBag()

    // MARK: - Init
    init(networkManager: NetworkManager,
         refreshInterval: Duration = NetworkViewModelImpl.defaultRefreshInterval,
         now: @escaping () -> Date = Date.init) {
        self.networkManager = networkManager
        self.refreshInterval = refreshInterval
        self.now = now
    }

    // MARK: - Protocol Methods & Properties
    var observableViewState: Observable<NetworkViewState> = .init(value: .initial)

    let title = "Network"

    private(set) var cards: [NetworkCard] = []

    private(set) var blocks: [LatestBlockRow] = []

    func viewDidLoad() {
        observableViewState.value = .loading
        startLoad(userInitiated: false)
    }

    func viewWillAppear() {
        guard autoRefreshTask == nil else { return }
        let task = Task { [weak self, refreshInterval] in
            while !Task.isCancelled {
                try? await Task.sleep(for: refreshInterval)
                guard !Task.isCancelled, let self else { return }
                if !self.isLoading {
                    await self.load(userInitiated: false)
                }
            }
        }
        autoRefreshTask = task
        tasks.add(task)
    }

    func viewDidDisappear() {
        autoRefreshTask?.cancel()
        autoRefreshTask = nil
    }

    func refresh() {
        refreshControlIsWaiting = true
        guard !isLoading else { return }
        startLoad(userInitiated: true)
    }

    func didSelectBlock(at index: Int) {
        guard latestBlocks.indices.contains(index) else { return }
        observableViewState.value = .openBlock(id: "\(latestBlocks[index].height)")
    }

    func didTapRichList() {
        observableViewState.value = .openRichList
    }

    func didTapCharts() {
        observableViewState.value = .openCharts
    }
}

// MARK: - Loading
private extension NetworkViewModelImpl {
    func startLoad(userInitiated: Bool) {
        tasks.add(Task { [weak self] in
            await self?.load(userInitiated: userInitiated)
        })
    }

    func load(userInitiated: Bool) async {
        guard !isLoading else { return }
        isLoading = true

        async let statusResult = Self.result { [networkManager] in try await networkManager.loadNetworkStatus() }
        async let feesResult = Self.result { [networkManager] in try await networkManager.loadFees() }
        async let supplyResult = Self.result { [networkManager] in try await networkManager.loadSupply() }
        async let blocksResult = Self.result { [networkManager] in try await networkManager.loadLatestBlocks() }
        let results = await (statusResult, feesResult, supplyResult, blocksResult)
        guard !Task.isCancelled else {
            isLoading = false
            return
        }

        // what failed keeps its last numbers
        if case .success(let value) = results.0 { status = value }
        if case .success(let value) = results.1 { fees = value }
        if case .success(let value) = results.2 { supply = value }
        if case .success(let value) = results.3 {
            latestBlocks = value
            await lookUpPoolNames()
        }

        let errors = [results.0.error, results.1.error, results.2.error, results.3.error].compactMap { $0 }
        let allFailed = errors.count == 4
        let hasContent = status != nil || fees != nil || supply != nil || !latestBlocks.isEmpty

        isLoading = false
        if allFailed, let error = errors.first {
            let text = (error as? NetworkError)?.description ?? "Something went wrong :/"
            if !hasContent {
                observableViewState.value = .failed(message: text)
            } else if userInitiated || refreshControlIsWaiting {
                observableViewState.value = .message(text: text)
            }
        } else {
            rebuild()
            observableViewState.value = .loaded
        }
        if refreshControlIsWaiting {
            refreshControlIsWaiting = false
            observableViewState.value = .endRefreshing
        }
    }

    /// Pool names of the miners not looked up yet; without them the blocks show the payout address.
    func lookUpPoolNames() async {
        let miners = Set(latestBlocks.compactMap(\.miner)).subtracting(lookedUpMiners)
        guard !miners.isEmpty else { return }
        guard let labels = try? await networkManager.loadLabels(for: miners.sorted()) else { return }
        lookedUpMiners.formUnion(miners)
        for (address, label) in labels {
            if let name = label.label {
                poolNames[address] = name
            }
        }
    }

    nonisolated static func result<T: Sendable>(_ operation: @Sendable () async throws -> T) async -> Result<T, Error> {
        do {
            return .success(try await operation())
        } catch {
            return .failure(error)
        }
    }
}

// MARK: - Presentation
private extension NetworkViewModelImpl {
    func rebuild() {
        cards = [summaryCard, mempoolCard, feesCard, supplyCard].compactMap { $0 }
        let now = now()
        blocks = latestBlocks.map { makeRow(for: $0, now: now) }
    }

    var summaryCard: NetworkCard? {
        guard let status else { return nil }
        var rows: [NetworkCard.Row] = [
            .init(title: "Block height", value: NetworkFormat.integer(status.blockCount)),
            .init(title: "Hashrate", value: NetworkFormat.hashrate(status.hashrate)),
        ]
        if let difficulty = latestBlocks.first?.difficulty {
            rows.append(.init(title: "Difficulty", value: NetworkFormat.integer(difficulty)))
        }
        if let price = status.priceUSD ?? fees?.priceUSD {
            rows.append(.init(title: "DOGE price", value: FiatFormatter.usd(price), link: .charts))
        }
        return NetworkCard(title: "Network", style: .highlighted, rows: rows)
    }

    var mempoolCard: NetworkCard? {
        let pending: Int
        let bytes: Int
        let nextBlockTxs: Int
        if let mempool = status?.mempool {
            pending = mempool.txs
            bytes = mempool.bytes
            nextBlockTxs = mempool.blocks.first { $0.blockNumber == 1 }?.txs ?? fees?.mempool.nextBlockTxs ?? 0
        } else if let mempool = fees?.mempool {
            pending = mempool.txs
            bytes = mempool.bytes
            nextBlockTxs = mempool.nextBlockTxs
        } else {
            return nil
        }
        return NetworkCard(title: "Mempool", style: .plain, rows: [
            .init(title: "Pending transactions", value: NetworkFormat.integer(pending)),
            .init(title: "Size", value: NetworkFormat.bytes(bytes)),
            .init(title: "In the next block", value: "\(NetworkFormat.integer(nextBlockTxs)) transactions"),
        ])
    }

    var feesCard: NetworkCard? {
        guard let fees else { return nil }
        return NetworkCard(title: "Fees", style: .plain, rows: [
            .init(title: "Lowest rate", value: NetworkFormat.feeRate(koinuPerByte: fees.feeRate.min)),
            .init(title: "Median rate", value: NetworkFormat.feeRate(koinuPerByte: fees.feeRate.median)),
            .init(title: "Highest rate", value: NetworkFormat.feeRate(koinuPerByte: fees.feeRate.max)),
            .init(title: "Simple payment (\(NetworkFormat.bytes(fees.simplePayment.bytes)))",
                  value: "\(fees.simplePayment.suggestedFee)".formatNumberString()),
        ])
    }

    var supplyCard: NetworkCard? {
        guard let supply else { return nil }
        return NetworkCard(title: "Supply", style: .plain, rows: [
            .init(title: "Total supply", value: "\(supply.supply)".formatNumberString()),
            .init(title: "Per block", value: "\(supply.perBlock)".formatNumberString()),
            .init(title: "Per year", value: "\(supply.perYear)".formatNumberString()),
            .init(title: "Inflation, next 12 months", value: NetworkFormat.percent(supply.inflationNext12Months)),
        ])
    }

    func makeRow(for block: BlockSummaryModel, now: Date) -> LatestBlockRow {
        let height = NetworkFormat.integer(block.height)
        let age = NetworkFormat.age(of: block.time, now: now)
        let size = NetworkFormat.bytes(block.size)
        let poolName = block.miner.flatMap { poolNames[$0] }
        let miner = poolName ?? block.miner?.shortAddress
        let transactions = block.txCount == 1 ? "1 transaction" : "\(NetworkFormat.integer(block.txCount)) transactions"
        let spokenParts = ["Block \(height)", age, transactions, size] + (miner.map { ["mined by \($0)"] } ?? [])
        return LatestBlockRow(
            height: height,
            age: age,
            details: "\(NetworkFormat.integer(block.txCount)) txs · \(size)",
            miner: miner,
            accessibilityLabel: spokenParts.joined(separator: ", "),
            minerIsAddress: miner != nil && poolName == nil
        )
    }
}

private extension Result {
    var error: Failure? {
        if case .failure(let error) = self { return error }
        return nil
    }
}
