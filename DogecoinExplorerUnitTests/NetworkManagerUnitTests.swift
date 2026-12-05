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

/// The most requests that were running at the same time.
private final class InFlightGauge: @unchecked Sendable {
    private let lock = NSLock()
    private var current = 0
    private(set) var peak = 0
    func enter() { lock.lock(); current += 1; peak = max(peak, current); lock.unlock() }
    func leave() { lock.lock(); current -= 1; lock.unlock() }
}

final class NetworkManagerUnitTests: XCTestCase {
    private let address = DogeChainFixtures.address

    /// A manager with the app's own client configuration, answering from fixtures instead of the network.
    private func manager(seen: Paths = Paths(), routes: [String: (Int, String)]) -> GabrielNetworkManager {
        manager(seen: seen) { request in
            let (status, body) = routes[request.url.path] ?? (404, #"{"error":"Not found","success":0}"#)
            return Gabriel.Response(status: status, body: Data(body.utf8))
        }
    }
    
    private func manager(seen: Paths = Paths(), transport: @escaping Gabriel.Transport) -> GabrielNetworkManager {
        GabrielNetworkManager(api: GabrielNetworkManager.makeAPI { request in
            seen.add(request.url.path)
            return try await transport(request)
        })
    }
    
    private static func page(_ hashes: [String]) -> String {
        let items = hashes.map { #"{"block":1,"hash":"\#($0)","price":"0.1","time":1700000000,"value":"1.0"}"# }
        return #"{"success":1,"transactions":[\#(items.joined(separator: ","))]}"#
    }
    
    private static func transaction(_ hash: String) -> String {
        #"{"data":{"transaction":{"hash":"\#(hash)","time":1700000000,"inputs":[],"outputs":[]}},"status":"success"}"#
    }
    
    private func expectError(_ expected: NetworkError, file: StaticString = #filePath, line: UInt = #line,
                             _ call: () async throws -> Void) async {
        do {
            try await call()
            XCTFail("expected \(expected)", file: file, line: line)
        } catch let error as NetworkError {
            XCTAssertEqual(error, expected, file: file, line: line)
        } catch {
            XCTFail("unexpected \(error)", file: file, line: line)
        }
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

    // MARK: - Pages
    func testPageKeepsTheOrderOfTheList() async throws {
        let hashes = ["a", "b", "c", "d"]
        let sut = manager { request in
            let path = request.url.path
            if path.hasSuffix("/1") && path.contains("/transactions/") {
                return Gabriel.Response(body: Data(Self.page(hashes).utf8))
            }
            let hash = String(path.split(separator: "/").last!)
            // the first transaction of the list answers last
            let delay = UInt64(hashes.count - hashes.firstIndex(of: hash)!) * 30_000_000
            try await Task.sleep(nanoseconds: delay)
            return Gabriel.Response(body: Data(Self.transaction(hash).utf8))
        }
        
        let loaded = try await sut.loadDetailedTransactionsPage(for: address, page: 1)
        
        XCTAssertEqual(loaded.map(\.transaction.hash), hashes)
    }
    
    func testAtMostFourTransactionsAreRequestedAtOnce() async throws {
        let hashes = (0..<10).map { "h\($0)" }
        let gauge = InFlightGauge()
        let sut = manager { request in
            let path = request.url.path
            if path.contains("/transactions/") {
                return Gabriel.Response(body: Data(Self.page(hashes).utf8))
            }
            gauge.enter()
            try await Task.sleep(nanoseconds: 20_000_000)
            gauge.leave()
            return Gabriel.Response(body: Data(Self.transaction(String(path.split(separator: "/").last!)).utf8))
        }
        
        let loaded = try await sut.loadDetailedTransactionsPage(for: address, page: 1)
        
        XCTAssertEqual(loaded.count, 10)
        XCTAssertLessThanOrEqual(gauge.peak, 4)
    }
    
    // MARK: - Errors
    func testNoConnectionIsReportedAsSuch() async {
        for kind in [Gabriel.Error.Kind.connect, .resolve] {
            await expectError(.noConnection) {
                _ = try await self.manager { _ in throw Gabriel.Error(kind) }.loadBalance(for: self.address)
            }
        }
        XCTAssertEqual(NetworkError.noConnection.description, "No internet connection")
    }
    
    func testTimeoutIsReportedAsSuch() async {
        await expectError(.timeout) {
            _ = try await self.manager { _ in throw Gabriel.Error(.timeout) }.loadBalance(for: self.address)
        }
    }
    
    func testAPIErrorMessageIsShown() async {
        let sut = manager(routes: ["/api/v1/address/balance/\(address)": (200, #"{"error":"Invalid address","success":0}"#)])
        await expectError(.api(message: "Invalid address")) {
            _ = try await sut.loadBalance(for: self.address)
        }
        XCTAssertEqual(NetworkError.api(message: "Invalid address").description, "Invalid address")
    }
    
    func testLongRetryAfterIsNotWaitedFor() async {
        let seen = Paths()
        let sut = manager(seen: seen) { _ in
            Gabriel.Response(status: 429, headers: ["Retry-After": "30"], body: Data(#"{"error":"Too many requests","success":0}"#.utf8))
        }
        let started = Date()
        
        await expectError(.httpError(statusCode: 429)) {
            _ = try await sut.loadBalance(for: self.address)
        }
        
        XCTAssertLessThan(Date().timeIntervalSince(started), 5)
        XCTAssertLessThanOrEqual(seen.all.count, 2)
    }
    
    /// The real dogechain.com API through Gabriel. Runs only with DOGE_LIVE=1 (TEST_RUNNER_DOGE_LIVE=1 for xcodebuild).
    func testLiveAPI() async throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["DOGE_LIVE"] != nil, "set DOGE_LIVE=1 to call the real API")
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
