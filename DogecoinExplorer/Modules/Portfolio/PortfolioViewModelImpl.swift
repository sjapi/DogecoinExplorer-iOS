//
//  PortfolioViewModelImpl.swift
//  DogecoinExplorer
//

import Foundation

/// The balances of the tracked addresses (`AddressBalances`), kept for `maxAge` seconds:
/// coming back to the list costs no requests.
final class PortfolioViewModelImpl: PortfolioViewModel {
    private let networkManager: NetworkManager
    private let storageManager: StorageManager
    private let priceService: PriceService
    private let maxAge: TimeInterval
    private let now: @Sendable () -> Date

    private var balances: [String: (balance: Decimal, date: Date)] = [:]
    private var loadTask: Task<Void, Never>?
    private let tasks = TaskBag()

    init(networkManager: NetworkManager, storageManager: StorageManager, priceService: PriceService,
         maxAge: TimeInterval = 60, now: @escaping @Sendable () -> Date = Date.init) {
        self.networkManager = networkManager
        self.storageManager = storageManager
        self.priceService = priceService
        self.maxAge = maxAge
        self.now = now
    }

    var observableViewState: Observable<PortfolioViewState> = .init(value: .hidden)

    func refresh() {
        let addresses = storageManager.trackedAddresses.map(\.address)
        loadTask?.cancel()
        guard !addresses.isEmpty else {
            observableViewState.value = .hidden
            return
        }

        let date = now()
        let missing = addresses.filter { address in
            guard let cached = balances[address] else { return true }
            return date.timeIntervalSince(cached.date) >= maxAge
        }
        if case .loaded = observableViewState.value {} else {
            observableViewState.value = .loading
        }

        loadTask = Task { [weak self, networkManager, priceService] in
            async let price = try? priceService.priceUSD()
            let loaded = await AddressBalances.load(of: missing, networkManager: networkManager)
            let usdPrice = await price
            guard !Task.isCancelled, let self else { return }
            for (address, balance) in loaded {
                self.balances[address] = (balance, date)
            }
            for address in missing where loaded[address] == nil {
                self.balances[address] = nil
            }
            self.show(addresses: addresses, price: usdPrice ?? nil)
        }
        tasks.add(loadTask!)
    }

    func balance(at row: Int) -> String? {
        let addresses = storageManager.trackedAddresses
        guard addresses.indices.contains(row), let balance = balances[addresses[row].address]?.balance else { return nil }
        return "\(balance)".formatNumberString()
    }
}

// MARK: - Private Methods
private extension PortfolioViewModelImpl {
    func show(addresses: [String], price: Decimal?) {
        let known = addresses.compactMap { balances[$0]?.balance }
        guard !known.isEmpty else {
            observableViewState.value = .failed
            return
        }
        let total = known.reduce(0, +)
        let left = addresses.count - known.count
        let note = left == 0 ? nil : "Without \(left) \(left == 1 ? "address" : "addresses") that could not be loaded"
        observableViewState.value = .loaded(Portfolio(
            doge: "\(total)".formatNumberString(),
            usd: price.map { FiatFormatter.usd(doge: total, price: $0) },
            note: note
        ))
    }
}
