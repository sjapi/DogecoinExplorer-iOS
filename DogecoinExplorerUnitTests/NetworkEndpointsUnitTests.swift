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

    // MARK: - Blocks
    func testBlockIdFromText() {
        XCTAssertEqual(BlockID("6000000"), .height(6000000))
        XCTAssertEqual(BlockID(" latest "), .latest)
        XCTAssertEqual(BlockID("F635B54546AAFBDDA593856C78DBB494166EE35FDE5493774BF5BC4646300FED"),
                       .hash("f635b54546aafbdda593856c78dbb494166ee35fde5493774bf5bc4646300fed"))
        XCTAssertNil(BlockID("12ab"))
        XCTAssertNil(BlockID("-1"))
        XCTAssertNil(BlockID(""))
        XCTAssertEqual(BlockID.height(5).pathComponent, "5")
        XCTAssertEqual(BlockID.latest.pathComponent, "latest")
    }

    func testLatestBlock() async throws {
        let block = try await manager(path: "/api/v3/block/latest", fixture: "v3-block-latest").loadBlock(.latest)

        XCTAssertEqual(requests.all, ["/api/v3/block/latest"])
        XCTAssertEqual(block.hash, "f635b54546aafbdda593856c78dbb494166ee35fde5493774bf5bc4646300fed")
        XCTAssertEqual(block.height, 6487390)
        XCTAssertEqual(block.previousBlockHash, "bcfa3f91a22f181f757004ea1abe17b0b977ba0d9ca0e8c27ac9e73af933ebef")
        XCTAssertNil(block.nextBlockHash)
        XCTAssertFalse(block.isOrphan)
        XCTAssertEqual(block.difficulty, decimal("57785783.90287036"))
        XCTAssertEqual(block.time, 1796570418)
        XCTAssertEqual(block.confirmations, 1)
        XCTAssertEqual(block.merkleRoot, "3fd30171401316459cd208ab76bc55232b3e3fc749c4d38f8a16d3a6ed04a239")
        XCTAssertEqual(block.txCount, 6)
        XCTAssertEqual(block.txs.count, 6)
        XCTAssertEqual(block.txs.first, "0d28e265ec01e1907866c6db352b8c743f8893098263979f7c8ac834c250a80c")
        XCTAssertEqual(block.reward, 10000)
        XCTAssertEqual(block.fees, decimal("4.426"))
        XCTAssertEqual(block.valueOut, decimal("2269751.16558902"))
        XCTAssertEqual(block.version, 6422788)
        XCTAssertEqual(block.nonce, 0)
        XCTAssertEqual(block.bits, "194a5315")
        XCTAssertEqual(block.size, 2628)
        XCTAssertEqual(block.weight, 10512)
        XCTAssertEqual(block.price, PriceModel(value: decimal("0.0481883"), currency: "USD"))
    }

    func testGenesisBlockByHeight() async throws {
        let block = try await manager(path: "/api/v3/block/0", fixture: "v3-block-genesis").loadBlock(.height(0))

        XCTAssertEqual(requests.all, ["/api/v3/block/0"])
        XCTAssertEqual(block.height, 0)
        XCTAssertNil(block.previousBlockHash)
        XCTAssertEqual(block.nextBlockHash, "82bc68038f6034c0596b6e313729793a887fded6e92a31fbdf70863f89d9bea2")
        XCTAssertEqual(block.reward, 88)
        XCTAssertNil(block.price)
    }

    func testBlockByHash() async throws {
        let hash = "1a91e3dace36e2be3bf030a65679fe821aa1d6ef92e7c9902eb318182c355691"
        let block = try await manager(path: "/api/v3/block/\(hash)", fixture: "v3-block-genesis").loadBlock(.hash(hash))

        XCTAssertEqual(block.hash, hash)
    }

    func testUnknownBlockSaysNotFound() async {
        do {
            _ = try await manager(path: "/api/v3/block/0", fixture: "v3-block-genesis").loadBlock(.height(99_999_999))
            XCTFail("expected an error")
        } catch {
            XCTAssertEqual(error as? NetworkError, .api(message: "not found"))
        }
    }

    func testLatestBlocks() async throws {
        let blocks = try await manager(path: "/api/v3/blocks/latest", fixture: "v3-blocks-latest").loadLatestBlocks()

        XCTAssertEqual(requests.all, ["/api/v3/blocks/latest"])
        XCTAssertEqual(blocks.map(\.height), [6487390, 6487389, 6487388])
        let newest = try XCTUnwrap(blocks.first)
        XCTAssertEqual(newest.time, 1796570418)
        XCTAssertEqual(newest.txCount, 6)
        XCTAssertEqual(newest.size, 2628)
        XCTAssertEqual(newest.weight, 10512)
        XCTAssertEqual(newest.version, 6422788)
        XCTAssertEqual(newest.miner, "DBfThwN6PMLrwcEfWBNqeqM1wbhdshbr5P")
        XCTAssertEqual(newest.difficulty, decimal("57785783.90287036"))
        XCTAssertEqual(newest.rewardAndFees, decimal("10004.426"))
        XCTAssertEqual(newest.price?.currency, "USD")
    }
}
