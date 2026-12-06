//
//  NetworkEndpointsUnitTests.swift
//  DogecoinExplorerUnitTests
//
//  Every v3 endpoint of GabrielNetworkManager: the path it asks for and what it decodes,
//  from answers of the real API saved in Fixtures (long lists trimmed).
//

import XCTest
import GabrielNet
@testable import DogecoinExplorer

/// The requests a stub transport received, path and query.
private final class Requests: @unchecked Sendable {
    private let lock = NSLock()
    private var items: [String] = []
    func add(_ url: URL) {
        lock.lock()
        items.append(url.query.map { "\(url.path)?\($0)" } ?? url.path)
        lock.unlock()
    }
    var all: [String] { lock.lock(); defer { lock.unlock() }; return items }
}

final class NetworkEndpointsUnitTests: XCTestCase {
    private let requests = Requests()

    /// A manager answering `body` (a fixture name or JSON) to the path `path`, 404 to anything else.
    private func manager(path: String, fixture: String) -> GabrielNetworkManager {
        let body = DogeChainFixtures.file(fixture)
        return GabrielNetworkManager(api: GabrielNetworkManager.makeAPI { [requests] request in
            requests.add(request.url)
            guard request.url.path == path else {
                return Gabriel.Response(status: 404, body: Data(#"{"data":{"error_message":"not found"},"status":"fail"}"#.utf8))
            }
            return Gabriel.Response(body: Data(body.utf8))
        })
    }

    private func decimal(_ text: String) -> Decimal { Decimal(string: text)! }

    // MARK: - Network status
    func testNetworkStatus() async throws {
        let status = try await manager(path: "/api/v3/network", fixture: "v3-network").loadNetworkStatus()

        XCTAssertEqual(requests.all, ["/api/v3/network"])
        XCTAssertEqual(status.network, "DOGE")
        XCTAssertEqual(status.blockCount, 6487390)
        XCTAssertEqual(status.bestBlockHash, "f635b54546aafbdda593856c78dbb494166ee35fde5493774bf5bc4646300fed")
        XCTAssertEqual(status.hashrate, decimal("2188768899405747"))
        XCTAssertEqual(status.priceUSD, decimal("0.04896067"))
        XCTAssertEqual(status.mempool.txs, 46)
        XCTAssertEqual(status.mempool.bytes, 44215)
        XCTAssertEqual(status.mempool.updatedAt, 1796570472)
        XCTAssertEqual(status.mempool.blocks.count, 6)
        let next = try XCTUnwrap(status.mempool.blocks.first)
        XCTAssertEqual(next.blockNumber, 1)
        XCTAssertEqual(next.txs, 46)
        XCTAssertEqual(next.bytes, 44215)
        XCTAssertEqual(next.minFeeRate, 1000)
        XCTAssertEqual(next.medianFeeRate, 31343)
        XCTAssertEqual(next.maxFeeRate, 405334)
    }

    func testFees() async throws {
        let fees = try await manager(path: "/api/v3/fees", fixture: "v3-fees").loadFees()

        XCTAssertEqual(requests.all, ["/api/v3/fees"])
        XCTAssertEqual(fees.feeRate, FeesModel.FeeRange(min: 1000, median: 31343, max: 405334))
        XCTAssertEqual(fees.leastFeeRate, 100)
        XCTAssertEqual(fees.suggestedFeeRate, 50000)
        XCTAssertTrue(fees.suggestedFeeBasis.hasPrefix("what recent blocks show"))
        XCTAssertEqual(fees.simplePayment, FeesModel.SimplePayment(bytes: 226, minFee: decimal("0.000226"), suggestedFee: decimal("0.12")))
        XCTAssertEqual(fees.medianFeePaid, decimal("0.16505685"))
        XCTAssertEqual(fees.medianFeePaidBlocks, 1000)
        XCTAssertEqual(fees.mempool, FeesModel.Mempool(bytes: 44215, nextBlockTxs: 46, txs: 46))
        XCTAssertEqual(fees.priceUSD, decimal("0.04896067"))
    }

    func testSupply() async throws {
        let supply = try await manager(path: "/api/v3/supply", fixture: "v3-supply").loadSupply()

        XCTAssertEqual(requests.all, ["/api/v3/supply"])
        XCTAssertEqual(supply.supply, decimal("157046402859.06806072"))
        XCTAssertEqual(supply.height, 6487390)
        XCTAssertEqual(supply.perBlock, 10000)
        XCTAssertEqual(supply.perYear, 5259600000)
        XCTAssertEqual(supply.inflationNext12Months, 0.0334907384330217, accuracy: 1e-12)
        let pace = try XCTUnwrap(supply.recentPace)
        XCTAssertEqual(pace.blockSeconds, 63.4, accuracy: 1e-9)
        XCTAssertEqual(pace.perYear, 4978507603)
        XCTAssertEqual(pace.inflationNext12Months, 0.03170087001271634, accuracy: 1e-12)
    }
}
