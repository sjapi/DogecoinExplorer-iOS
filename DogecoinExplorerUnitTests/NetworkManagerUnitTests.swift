//
//  NetworkManagerUnitTests.swift
//  DogecoinExplorerUnitTests
//

import XCTest
import GabrielNet
@testable import DogecoinExplorer

/// Paths the stub transport was asked for, from parallel requests.
private final class Paths: @unchecked Sendable {
    private let lock = NSLock()
    private var items: [String] = []
    func add(_ path: String) { lock.lock(); items.append(path); lock.unlock() }
    var all: [String] { lock.lock(); defer { lock.unlock() }; return items }
}

final class NetworkManagerUnitTests: XCTestCase {
    private let address = DogeChainFixtures.address

    /// A manager whose Gabriel client answers from fixtures instead of the network.
    private func manager(seen: Paths = Paths(), routes: [String: (Int, String)]) -> GabrielNetworkManager {
        let api = Gabriel(baseURL: URL(string: "https://dogechain.com/api")!) {
            $0.retry = .none
            $0.transport = { request in
                seen.add(request.url.path)
                let (status, body) = routes[request.url.path] ?? (404, #"{"error":"Not found","success":0}"#)
                return Gabriel.Response(status: status, body: Data(body.utf8))
            }
        }
        return GabrielNetworkManager(api: api)
    }

    func testLoadsBalance() async throws {
        let seen = Paths()
        let balance = try await manager(seen: seen, routes: [
            "/api/v1/address/balance/\(address)": (200, DogeChainFixtures.balance),
        ]).loadBalance(for: address)
        XCTAssertEqual(balance.confirmed, "62235.38467666")
        XCTAssertEqual(seen.all, ["/api/v1/address/balance/\(address)"])
    }

    func testLoadsTransactionsCount() async throws {
        let count = try await manager(routes: [
            "/api/v1/address/transaction_count/\(address)": (200, DogeChainFixtures.transactionCount),
        ]).loadTransactionsCount(for: address)
        XCTAssertEqual(count.info.received, 1404)
    }

    func testLoadsEveryTransactionOfAPage() async throws {
        let seen = Paths()
        let page = try await manager(seen: seen, routes: [
            "/api/v1/address/transactions/\(address)/2": (200, DogeChainFixtures.transactionsPage),
            "/api/v3/tx/\(DogeChainFixtures.hash)": (200, DogeChainFixtures.transaction),
        ]).loadDetailedTransactionsPage(for: address, page: 2)
        XCTAssertEqual(page.map(\.transaction.hash), [DogeChainFixtures.hash])
        XCTAssertEqual(Set(seen.all), ["/api/v1/address/transactions/\(address)/2", "/api/v3/tx/\(DogeChainFixtures.hash)"])
    }

    func testUnknownAddressIsAnHTTPError() async {
        do {
            _ = try await manager(routes: [:]).loadBalance(for: "nope")
            XCTFail("expected an error")
        } catch NetworkError.httpError(let status) {
            XCTAssertEqual(status, 404)
            XCTAssertEqual(NetworkError.httpError(statusCode: status).description, "Address not found")
        } catch {
            XCTFail("unexpected \(error)")
        }
    }

    func testUnexpectedJSONIsADecodeError() async {
        do {
            _ = try await manager(routes: ["/api/v1/address/balance/\(address)": (200, #"{"balance":1}"#)]).loadBalance(for: address)
            XCTFail("expected an error")
        } catch NetworkError.decodeError {
        } catch {
            XCTFail("unexpected \(error)")
        }
    }

    /// The real dogechain.com API through Gabriel. Set DOGE_OFFLINE=1 to skip.
    func testLiveAPI() async throws {
        try XCTSkipIf(ProcessInfo.processInfo.environment["DOGE_OFFLINE"] != nil, "offline")
        let manager = GabrielNetworkManager.shared
        let balance = try await manager.loadBalance(for: address)
        XCTAssertFalse(balance.balance.isEmpty)
        let count = try await manager.loadTransactionsCount(for: address)
        XCTAssertGreaterThan(count.info.total, 0)
        let page = try await manager.loadDetailedTransactionsPage(for: address, page: 1)
        XCTAssertFalse(page.isEmpty)
        XCTAssertTrue(page.allSatisfy { $0.transaction.hash?.isEmpty == false })
    }
}
