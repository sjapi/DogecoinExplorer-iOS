//
//  RichListViewModelImpl.swift
//  DogecoinExplorer
//

import Foundation

final class RichListViewModelImpl: RichListViewModel {
    private let networkManager: NetworkManager

    private var models: [RichListModel.Row] = []
    private var loadedPage = 0
    private var totalRows = 0
    private var isLoadingPage = false
    private var isLoadingAddress = false
    /// Cancels the requests when the view model is freed.
    private let tasks = TaskBag()

    // MARK: - Init
    init(networkManager: NetworkManager) {
        self.networkManager = networkManager
    }

    // MARK: - Protocol Methods & Properties
    var observableViewState: Observable<RichListViewState> = .init(value: .initial)

    let title = "Rich list"

    private(set) var subtitle = ""

    private(set) var rows: [RichListRow] = []

    var allRowsLoaded: Bool {
        loadedPage > 0 && models.count >= totalRows
    }

    func viewDidLoad() {
        observableViewState.value = .loading
        loadPage(1)
    }

    func loadMore() {
        guard loadedPage > 0, !allRowsLoaded else { return }
        loadPage(loadedPage + 1)
    }

    func didSelectRow(at index: Int) {
        guard models.indices.contains(index), let address = models[index].address, !isLoadingAddress else { return }
        isLoadingAddress = true
        observableViewState.value = .startLoader
        tasks.add(Task { [weak self, networkManager] in
            let result = await Self.result { try await networkManager.loadAddressInfo(for: address) }
            guard let self, !Task.isCancelled else { return }
            isLoadingAddress = false
            switch result {
            case .success(let model):
                observableViewState.value = .push(model: model)
            case .failure(let error):
                observableViewState.value = .message(text: Self.text(for: error))
            }
            observableViewState.value = .finishLoader
        })
    }
}

// MARK: - Private Methods
private extension RichListViewModelImpl {
    func loadPage(_ page: Int) {
        guard !isLoadingPage else { return }
        isLoadingPage = true
        let isFirstPage = page == 1
        if !isFirstPage {
            observableViewState.value = .startLoadMore
        }
        tasks.add(Task { [weak self, networkManager] in
            let result = await Self.result { try await networkManager.loadRichList(page: page) }
            guard let self, !Task.isCancelled else { return }
            isLoadingPage = false
            switch result {
            case .success(let model):
                append(model)
                observableViewState.value = isFirstPage ? .loaded : .finishLoadMore
                if allRowsLoaded || model.rows.isEmpty {
                    totalRows = models.count
                    observableViewState.value = .allRowsLoaded
                }
            case .failure(let error):
                let text = Self.text(for: error)
                if isFirstPage {
                    observableViewState.value = .failed(message: text)
                } else {
                    observableViewState.value = .message(text: text)
                    observableViewState.value = .finishLoadMore
                }
            }
        })
    }

    func append(_ model: RichListModel) {
        loadedPage = model.page
        totalRows = model.totalRows
        let known = Set(models.map(\.rank))
        let newRows = model.rows.filter { !known.contains($0.rank) }
        models += newRows
        rows += newRows.map(Self.makeRow)
        // no-break spaces: a number does not break across lines
        let count = NetworkFormat.integer(model.totalRows).replacingOccurrences(of: " ", with: "\u{00A0}")
        let height = NetworkFormat.integer(model.height).replacingOccurrences(of: " ", with: "\u{00A0}")
        subtitle = "The \(count) richest addresses at block \(height)"
    }

    static func makeRow(_ row: RichListModel.Row) -> RichListRow {
        let name = row.label ?? row.address?.shortAddress ?? "Non-standard script"
        let balance = "\(row.balance)".formatNumberString()
        let share = NetworkFormat.percent(row.shareOfSupply)
        let spokenName = [row.label, row.address ?? (row.label == nil ? name : nil)].compactMap { $0 }
        let spoken = ["Rank \(row.rank)"] + spokenName + [balance, "\(share) of the supply"]
        return RichListRow(
            rank: "#\(row.rank)",
            name: name,
            balance: balance,
            share: share,
            accessibilityLabel: spoken.joined(separator: ", "),
            isSelectable: row.address != nil,
            nameIsAddress: row.label == nil && row.address != nil
        )
    }

    static func text(for error: Error) -> String {
        (error as? NetworkError)?.description ?? "Something went wrong :/"
    }

    nonisolated static func result<T: Sendable>(_ operation: @Sendable () async throws -> T) async -> Result<T, Error> {
        do {
            return .success(try await operation())
        } catch {
            return .failure(error)
        }
    }
}
