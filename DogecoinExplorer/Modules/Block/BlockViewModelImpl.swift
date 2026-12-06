//
//  BlockViewModelImpl.swift
//  DogecoinExplorer
//

import Foundation

final class BlockViewModelImpl: BlockViewModel {
    /// The block lists every transaction id at once: they are shown this many at a time.
    static let transactionsPageSize = 50

    private let networkManager: NetworkManager
    private let tasks = TaskBag()
    private var block: BlockModel?
    /// The pool name, or the shortened payout address; nil until the coinbase is looked up.
    private var miner: String?
    private var shownTransactions = 0
    private var transactionTask: Task<Void, Never>?

    /// `blockID`: a height ("6000000") or a block hash.
    init(blockID: String, networkManager: NetworkManager) {
        self.blockID = blockID
        self.networkManager = networkManager
    }

    /// A block loaded already, by search.
    init(block: BlockModel, networkManager: NetworkManager) {
        self.blockID = block.hash
        self.block = block
        self.networkManager = networkManager
    }

    // MARK: - Protocol Methods & Properties
    var observableViewState: Observable<BlockViewState> = .init(value: .initial)

    let blockID: String

    var title: String {
        if let block {
            return "Block \(NetworkFormat.integer(block.height))"
        }
        let id = blockID.count > 20 ? blockID.shorten(prefix: 6, suffix: 6) : blockID
        return "Block \(id)"
    }

    private(set) var cards: [NetworkCard] = []

    var transactionsTitle: String {
        "Transactions (\(NetworkFormat.integer(block?.txs.count ?? 0)))"
    }

    private(set) var transactions: [BlockTransactionRow] = []

    var hasMoreTransactions: Bool {
        shownTransactions < (block?.txs.count ?? 0)
    }

    var hasPreviousBlock: Bool { block?.previousBlockHash != nil }

    var hasNextBlock: Bool { block?.nextBlockHash != nil }

    func viewDidLoad() {
        if let block {
            show(block)
        } else {
            load()
        }
    }

    func retry() {
        load()
    }

    func loadMoreTransactions() {
        guard let block, hasMoreTransactions else { return }
        let end = min(shownTransactions + Self.transactionsPageSize, block.txs.count)
        transactions += (shownTransactions..<end).map { makeRow(txid: block.txs[$0], index: $0) }
        shownTransactions = end
        observableViewState.value = .transactionsAppended
    }

    func didSelectTransaction(at index: Int) {
        guard let block, index < shownTransactions, transactionTask == nil else { return }
        let txid = block.txs[index]
        observableViewState.value = .startLoader
        transactionTask = Task { [weak self, networkManager] in
            let result: Result<TransactionInfoModel, Error>
            do {
                result = .success(try await networkManager.loadTransaction(hash: txid))
            } catch {
                result = .failure(error)
            }
            guard let self else { return }
            transactionTask = nil
            switch result {
            case .success(let model):
                observableViewState.value = .openTransaction(model: model)
            case .failure(let error):
                observableViewState.value = .message(text: Self.message(for: error, notFound: "Transaction not found"))
            }
            observableViewState.value = .finishLoader
        }
        tasks.add(transactionTask!)
    }

    func didTapPreviousBlock() {
        guard let hash = block?.previousBlockHash else { return }
        observableViewState.value = .openBlock(id: hash)
    }

    func didTapNextBlock() {
        guard let hash = block?.nextBlockHash else { return }
        observableViewState.value = .openBlock(id: hash)
    }
}

// MARK: - Loading
private extension BlockViewModelImpl {
    func load() {
        guard let id = BlockID(blockID) else {
            observableViewState.value = .failed(message: "Block not found")
            return
        }
        observableViewState.value = .loading
        tasks.add(Task { [weak self, networkManager] in
            let result: Result<BlockModel, Error>
            do {
                result = .success(try await networkManager.loadBlock(id))
            } catch {
                result = .failure(error)
            }
            guard let self else { return }
            switch result {
            case .success(let block):
                self.block = block
                show(block)
            case .failure(let error):
                observableViewState.value = .failed(message: Self.message(for: error, notFound: "Block not found"))
            }
        })
    }

    func show(_ block: BlockModel) {
        transactions = []
        shownTransactions = 0
        let end = min(Self.transactionsPageSize, block.txs.count)
        transactions = (0..<end).map { makeRow(txid: block.txs[$0], index: $0) }
        shownTransactions = end
        cards = makeCards(for: block)
        observableViewState.value = .loaded
        if miner == nil, let coinbase = block.txs.first {
            tasks.add(Task { [weak self] in await self?.lookUpMiner(coinbase: coinbase) })
        }
    }

    /// The block itself does not say who mined it: the coinbase pays the miner, and the labels name its pool.
    func lookUpMiner(coinbase: String) async {
        guard let transaction = try? await networkManager.loadTransaction(hash: coinbase),
              let address = transaction.transaction.outputs?.lazy.compactMap(\.address).first else { return }
        let labels = (try? await networkManager.loadLabels(for: [address])) ?? [:]
        miner = labels[address]?.label ?? address.shorten(prefix: 6, suffix: 6)
        guard let block else { return }
        cards = makeCards(for: block)
        observableViewState.value = .loaded
    }

    /// An unknown height is refused with 400, an unknown hash with 404, both with a reason: either means not found.
    nonisolated static func message(for error: Error, notFound: String) -> String {
        guard let error = error as? NetworkError else { return "Something went wrong :(" }
        switch error {
        case .api, .httpError(statusCode: 400), .httpError(statusCode: 404):
            return notFound
        default:
            return error.description
        }
    }
}

// MARK: - Presentation
private extension BlockViewModelImpl {
    func makeCards(for block: BlockModel) -> [NetworkCard] {
        var summary: [NetworkCard.Row] = [
            .init(title: "Height", value: NetworkFormat.integer(block.height)),
            .init(title: "Mined", value: block.time.formatUnixTime(style: .detailed)),
            .init(title: "Confirmations", value: NetworkFormat.integer(block.confirmations)),
            .init(title: "Transactions", value: NetworkFormat.integer(block.txCount)),
        ]
        if let miner {
            summary.append(.init(title: "Miner", value: miner))
        }
        if block.isOrphan {
            summary.append(.init(title: "Status", value: "Orphaned"))
        }
        var amounts: [NetworkCard.Row] = [
            .init(title: "Reward", value: "\(block.reward)".formatNumberString()),
            .init(title: "Fees", value: "\(block.fees)".formatNumberString()),
            .init(title: "Total output", value: "\(block.valueOut)".formatNumberString()),
        ]
        if let price = block.price?.value {
            amounts.append(.init(title: "DOGE price then", value: FiatFormatter.usd(price)))
        }
        let details: [NetworkCard.Row] = [
            .init(title: "Hash", value: Self.shortHash(block.hash)),
            .init(title: "Merkle root", value: Self.shortHash(block.merkleRoot)),
            .init(title: "Size", value: NetworkFormat.bytes(block.size)),
            .init(title: "Difficulty", value: NetworkFormat.integer(block.difficulty)),
            .init(title: "Version", value: "\(block.version)"),
            .init(title: "Nonce", value: "\(block.nonce)"),
            .init(title: "Bits", value: block.bits),
        ]
        return [
            NetworkCard(title: "Block", style: .highlighted, rows: summary),
            NetworkCard(title: "Amounts", style: .plain, rows: amounts),
            NetworkCard(title: "Details", style: .plain, rows: details),
        ]
    }

    func makeRow(txid: String, index: Int) -> BlockTransactionRow {
        let subtitle = index == 0 ? "Coinbase" : nil
        let spoken = ["Transaction \(index + 1)", subtitle, txid.shorten(prefix: 6, suffix: 6)].compactMap { $0 }
        return BlockTransactionRow(title: txid, subtitle: subtitle, accessibilityLabel: spoken.joined(separator: ", "))
    }

    static func shortHash(_ hash: String) -> String {
        hash.count > 20 ? hash.shorten(prefix: 8, suffix: 8) : hash
    }
}
