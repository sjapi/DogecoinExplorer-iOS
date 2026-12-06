//
//  PriceService.swift
//  DogecoinExplorer
//

import Foundation

/// The current DOGE price, shared by the screens.
protocol PriceService: Sendable {
    /// One DOGE in US dollars; nil when the API does not know it.
    func priceUSD() async throws -> Decimal?
}

/// The price from v3/network, kept for `maxAge` seconds; screens asking at once share one request.
actor CachedPriceService: PriceService {
    static let shared = CachedPriceService(networkManager: GabrielNetworkManager.shared)

    private let networkManager: NetworkManager
    private let maxAge: TimeInterval
    private let now: @Sendable () -> Date

    private var cached: (price: Decimal?, date: Date)?
    private var inFlight: Task<Decimal?, Error>?

    init(networkManager: NetworkManager, maxAge: TimeInterval = 60, now: @escaping @Sendable () -> Date = Date.init) {
        self.networkManager = networkManager
        self.maxAge = maxAge
        self.now = now
    }

    func priceUSD() async throws -> Decimal? {
        if let cached, now().timeIntervalSince(cached.date) < maxAge {
            return cached.price
        }
        if let inFlight {
            return try await inFlight.value
        }

        let task = Task { [networkManager] in
            try await networkManager.loadNetworkStatus().priceUSD
        }
        inFlight = task
        defer { inFlight = nil }
        let price = try await task.value
        cached = (price, now())
        return price
    }
}
