//
//  AddressBalances.swift
//  DogecoinExplorer
//
//  Shared with the widget extension.
//

import Foundation

/// The balances of a few addresses: one v3/address request each (its first page has the totals), a few at a time.
enum AddressBalances {
    /// Balances requested at the same time, to stay far from the API's rate limit.
    static let maxParallelRequests = 3

    /// The balances that loaded; a failed address is left out.
    static func load(of addresses: [String], networkManager: NetworkManager) async -> [String: Decimal] {
        await withTaskGroup(of: (String, Decimal?).self) { group in
            var result: [String: Decimal] = [:]
            var next = 0
            func addTask() {
                let address = addresses[next]
                next += 1
                group.addTask {
                    let balance = try? await networkManager.loadAddress(address, page: 1).summary.balance
                    return (address, balance)
                }
            }
            while next < min(maxParallelRequests, addresses.count) { addTask() }
            for await (address, balance) in group {
                if let balance { result[address] = balance }
                if next < addresses.count { addTask() }
            }
            return result
        }
    }
}
