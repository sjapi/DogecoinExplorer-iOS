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
            seen.add(request.url.query.map { "\(request.url.path)?\($0)" } ?? request.url.path)
            return try await transport(request)
        })
    }
    
    private static func page(_ hashes: [String], page: Int = 1) -> String {
        let items = hashes.map {
            #"{"hash":"\#($0)","value_sent":"0.00000000","value_received":"1.00000000","balance_change":"1.00000000","time":1700000000,"block":1,"price":{"value":"0.1","currency":"USD"}}"#
        }
        return #"{"data":{"address":"\#(DogeChainFixtures.address)","label":null,"page":\#(page),"summary":{"txs_sent":0,"txs_received":\#(hashes.count),"txs_total":\#(hashes.count),"confirmed_balance":"1.00000000","unconfirmed_balance":"0.00000000","confirmed_received":"1.00000000"},"transactions":[\#(items.joined(separator: ","))]},"status":"success"}"#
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

    func testLoadsAnAddressPageInOneRequest() async throws {
        let seen = Paths()
        let page = try await manager(seen: seen, routes: [
            "/api/v3/address/\(address)": (200, DogeChainFixtures.file("v3-address")),
        ]).loadAddress(address, page: 2)
        XCTAssertEqual(page.summary.confirmedBalance, Decimal(string: "62235.38467666"))
        XCTAssertEqual(page.summary.txsTotal, 1488)
        XCTAssertEqual(page.transactions.map(\.hash).first, DogeChainFixtures.hash)
        XCTAssertEqual(seen.all, ["/api/v3/address/\(address)?page=2"])
    }

    func testAddressInfoHasTheSummaryAndEveryTransactionInDetail() async throws {
        let seen = Paths()
        let second = "117ba721ae74124b44f5ee071c60027b899e5e815638a3165b6049a6d4d5f9a0"
        let info = try await manager(seen: seen, routes: [
            "/api/v3/address/\(address)": (200, DogeChainFixtures.file("v3-address")),
            "/api/v3/tx/\(DogeChainFixtures.hash)": (200, DogeChainFixtures.transaction),
            "/api/v3/tx/\(second)": (200, Self.transaction(second)),
        ]).loadAddressInfo(for: address, page: 1)
        XCTAssertEqual(info.summary.txsReceived, 1404)
        XCTAssertEqual(info.page, 1)
        XCTAssertEqual(info.loadedTransactions.map(\.transaction.hash), [DogeChainFixtures.hash, second])
        XCTAssertEqual(info.loadedTransactions.first?.transaction.outputs?.count, 2)
        XCTAssertEqual(Set(seen.all), ["/api/v3/address/\(address)?page=1", "/api/v3/tx/\(DogeChainFixtures.hash)", "/api/v3/tx/\(second)"])
    }

    func testLoadsATransaction() async throws {
        let transaction = try await manager(routes: [
            "/api/v3/tx/\(DogeChainFixtures.hash)": (200, DogeChainFixtures.transaction),
        ]).loadTransaction(hash: DogeChainFixtures.hash)
        XCTAssertEqual(transaction.transaction.fee, "0.00226000")
    }

    func testUnknownAddressIsAnHTTPError() async {
        do {
            _ = try await manager(routes: [:]).loadAddress("nope", page: 1)
            XCTFail("expected an error")
        } catch NetworkError.httpError(let status) {
            XCTAssertEqual(status, 404)
            XCTAssertEqual(NetworkError.httpError(statusCode: status).description, "Address not found")
        } catch {
            XCTFail("unexpected \(error)")
        }
    }

    func testV3FailureMessageIsShown() async {
        let sut = manager(routes: ["/api/v3/address/nope": (400, #"{"data":{"error_message":"invalid address"},"status":"fail"}"#)])
        await expectError(.api(message: "invalid address")) {
            _ = try await sut.loadAddress("nope", page: 1)
        }
    }

    func testUnexpectedJSONIsADecodeError() async {
        do {
            _ = try await manager(routes: ["/api/v3/address/\(address)": (200, #"{"data":{"page":1},"status":"success"}"#)]).loadAddress(address, page: 1)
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
            if path.contains("/address/") {
                return Gabriel.Response(body: Data(Self.page(hashes).utf8))
            }
            let hash = String(path.split(separator: "/").last!)
            // the first transaction of the list answers last
            let delay = UInt64(hashes.count - hashes.firstIndex(of: hash)!) * 30_000_000
            try await Task.sleep(nanoseconds: delay)
            return Gabriel.Response(body: Data(Self.transaction(hash).utf8))
        }
        
        let loaded = try await sut.loadAddressInfo(for: address, page: 1).loadedTransactions
        
        XCTAssertEqual(loaded.map(\.transaction.hash), hashes)
    }
    
    func testAtMostFourTransactionsAreRequestedAtOnce() async throws {
        let hashes = (0..<10).map { "h\($0)" }
        let gauge = InFlightGauge()
        let sut = manager { request in
            let path = request.url.path
            if path.contains("/address/") {
                return Gabriel.Response(body: Data(Self.page(hashes).utf8))
            }
            gauge.enter()
            try await Task.sleep(nanoseconds: 20_000_000)
            gauge.leave()
            return Gabriel.Response(body: Data(Self.transaction(String(path.split(separator: "/").last!)).utf8))
        }
        
        let loaded = try await sut.loadAddressInfo(for: address, page: 1).loadedTransactions
        
        XCTAssertEqual(loaded.count, 10)
        XCTAssertLessThanOrEqual(gauge.peak, 4)
    }
    
    // MARK: - Errors
    func testNoConnectionIsReportedAsSuch() async {
        for kind in [Gabriel.Error.Kind.connect, .resolve] {
            await expectError(.noConnection) {
                _ = try await self.manager { _ in throw Gabriel.Error(kind) }.loadAddress(self.address, page: 1)
            }
        }
        XCTAssertEqual(NetworkError.noConnection.description, "No internet connection")
    }
    
    func testTimeoutIsReportedAsSuch() async {
        await expectError(.timeout) {
            _ = try await self.manager { _ in throw Gabriel.Error(.timeout) }.loadAddress(self.address, page: 1)
        }
    }
    
    func testAPIErrorMessageIsShown() async {
        let sut = manager(routes: ["/api/v3/address/\(address)": (200, #"{"error":"Invalid address","success":0}"#)])
        await expectError(.api(message: "Invalid address")) {
            _ = try await sut.loadAddress(self.address, page: 1)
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
            _ = try await sut.loadAddress(self.address, page: 1)
        }
        
        XCTAssertLessThan(Date().timeIntervalSince(started), 5)
        XCTAssertLessThanOrEqual(seen.all.count, 2)
    }
    
    /// The real dogechain.com API through Gabriel. Runs only with DOGE_LIVE=1 (TEST_RUNNER_DOGE_LIVE=1 for xcodebuild).
    func testLiveAPI() async throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["DOGE_LIVE"] != nil, "set DOGE_LIVE=1 to call the real API")
        let manager = GabrielNetworkManager.shared
        let info = try await manager.loadAddressInfo(for: address, page: 1)
        XCTAssertGreaterThan(info.summary.txsTotal, 0)
        let page = info.loadedTransactions
        XCTAssertFalse(page.isEmpty)
        XCTAssertTrue(page.allSatisfy { $0.transaction.hash?.isEmpty == false })
        // every other v3 endpoint decodes the real answer
        _ = try await manager.loadNetworkStatus()
        _ = try await manager.loadFees()
        _ = try await manager.loadSupply()
        let blocks = try await manager.loadLatestBlocks()
        _ = try await manager.loadBlock(.latest)
        _ = try await manager.loadBlock(.height(0))
        let found = try await manager.find("6000000")
        XCTAssertEqual(found, .block(.height(6000000)))
        let richList = try await manager.loadRichList(page: 10)
        XCTAssertEqual(richList.rows.count, 100)
        _ = try await manager.loadLabels(for: blocks.compactMap(\.miner))
        for series in ChartSeries.allCases {
            _ = try await manager.loadChart(series, interval: .day)
        }
    }
}
