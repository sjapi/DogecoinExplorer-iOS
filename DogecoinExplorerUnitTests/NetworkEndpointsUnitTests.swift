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

    // MARK: - Search
    func testFindABlock() async throws {
        let result = try await manager(path: "/api/v3/find", fixture: "v3-find-height").find("6000000")
        XCTAssertEqual(requests.all, ["/api/v3/find?q=6000000"])
        XCTAssertEqual(result, .block(.height(6000000)))
    }

    func testFindAnAddress() async throws {
        let result = try await manager(path: "/api/v3/find", fixture: "v3-find-address").find(DogeChainFixtures.address)
        XCTAssertEqual(result, .address(DogeChainFixtures.address))
    }

    func testFindATransaction() async throws {
        let result = try await manager(path: "/api/v3/find", fixture: "v3-find-tx").find(DogeChainFixtures.hash)
        XCTAssertEqual(result, .transaction(DogeChainFixtures.hash))
    }

    func testFindNothing() async throws {
        let result = try await manager(path: "/api/v3/find", fixture: "v3-find-none").find("zzzz")
        XCTAssertEqual(result, .none)
    }

    func testFindEncodesTheQuery() async throws {
        _ = try await manager(path: "/api/v3/find", fixture: "v3-find-none").find(" a&b=c ")
        XCTAssertEqual(requests.all, ["/api/v3/find?q=a%26b%3Dc"])
    }

    // MARK: - Rich list
    func testRichList() async throws {
        let list = try await manager(path: "/api/v3/richlist", fixture: "v3-richlist").loadRichList(page: 2)

        XCTAssertEqual(requests.all, ["/api/v3/richlist?page=2"])
        XCTAssertEqual(list.height, 6487390)
        XCTAssertEqual(list.page, 1)
        XCTAssertEqual(list.time, 1796570418)
        XCTAssertEqual(list.supply, decimal("157046402859.06806072"))
        XCTAssertEqual(list.totalRows, 1000)
        XCTAssertEqual(list.rows.map(\.rank), [1, 2])
        let first = try XCTUnwrap(list.rows.first)
        XCTAssertEqual(first.address, "DEgDVFa2DoW1533dxeDVdTxQFhMzs1pMke")
        XCTAssertEqual(first.balance, decimal("27164003668.40032381"))
        XCTAssertEqual(first.shareOfSupply, 0.17296800928816586, accuracy: 1e-12)
        XCTAssertEqual(first.txCount, 365)
        XCTAssertEqual(first.received, decimal("59152971185.89843806"))
        XCTAssertEqual(first.sent, decimal("31988967517.49811425"))
        XCTAssertEqual(first.firstSeen, RichListModel.Seen(height: 4709161, time: 1683571770))
        XCTAssertEqual(first.lastSeen, RichListModel.Seen(height: 6440444, time: 1793595732))
        XCTAssertEqual(first.delta24h, 0)
        XCTAssertNil(first.delta7d)
        XCTAssertNil(first.label)
        XCTAssertEqual(list.rows.last?.delta24h, decimal("20193460.75529222"))
    }

    // MARK: - Labels
    func testLabels() async throws {
        let pools = ["DBfThwN6PMLrwcEfWBNqeqM1wbhdshbr5P", "DTZSTXecLmSXpRGSfht4tAMyqra1wsL7xb"]
        let labels = try await manager(path: "/api/v3/labels", fixture: "v3-labels")
            .loadLabels(for: pools + [DogeChainFixtures.address])

        XCTAssertEqual(requests.all, ["/api/v3/labels?a=\(pools[0])&a=\(pools[1])&a=\(DogeChainFixtures.address)"])
        XCTAssertEqual(labels.count, 2)
        XCTAssertNil(labels[DogeChainFixtures.address])
        let dutch = try XCTUnwrap(labels[pools[0]])
        XCTAssertEqual(dutch.address, pools[0])
        XCTAssertEqual(dutch.label, "Mining-Dutch")
        XCTAssertEqual(dutch.kind, "mining_pool")
        XCTAssertEqual(dutch.source, "parent_coinbase_tag")
        XCTAssertFalse(dutch.conflict)
        XCTAssertEqual(labels[pools[1]]?.label, "AntPool")
    }

    func testNoAddressesNeedNoLabelRequest() async throws {
        let labels = try await manager(path: "/api/v3/labels", fixture: "v3-labels").loadLabels(for: [])
        XCTAssertTrue(labels.isEmpty)
        XCTAssertTrue(requests.all.isEmpty)
    }

    // MARK: - Charts
    func testNumberChart() async throws {
        let chart = try await manager(path: "/api/v3/chart/hashrate", fixture: "v3-chart-hashrate")
            .loadChart(.hashrate, interval: .day)

        XCTAssertEqual(requests.all, ["/api/v3/chart/hashrate?interval=day"])
        XCTAssertEqual(chart.series, "hashrate")
        XCTAssertEqual(chart.interval, "day")
        XCTAssertEqual(chart.points.map(\.time), [1386288000, 1386460800, 1796515200])
        XCTAssertEqual(try XCTUnwrap(chart.points.last?.value), 2411676196516166, accuracy: 1)
        XCTAssertNil(chart.points.last?.breakdown)
    }

    func testObjectChart() async throws {
        let chart = try await manager(path: "/api/v3/chart/pool_share", fixture: "v3-chart-pool-share")
            .loadChart(.poolShare, interval: .day)

        XCTAssertEqual(requests.all, ["/api/v3/chart/pool_share?interval=day"])
        let last = try XCTUnwrap(chart.points.last)
        XCTAssertNil(last.value)
        XCTAssertEqual(last.breakdown?["AntPool"], .number(170))
        XCTAssertEqual(last.breakdown?["AntPool"]?.number, 170)
        XCTAssertEqual(last.breakdown?.count, 10)
    }

    func testNestedObjectChart() async throws {
        let chart = try await manager(path: "/api/v3/chart/transfers", fixture: "v3-chart-transfers")
            .loadChart(.transfers, interval: .day)

        let bucket = try XCTUnwrap(chart.points.first?.breakdown?["ge_1m"])
        XCTAssertEqual(bucket, .object(["count": .number(192), "sent": .string("1955865099.09447661")]))
        XCTAssertEqual(bucket["sent"]?.number, 1955865099.09447661)
    }

    func testChartPointNotYetKnown() throws {
        let point = try JSONDecoder().decode(ChartPoint.self, from: Data(#"{"t":1,"label":"","v":null}"#.utf8))
        XCTAssertEqual(point.time, 1)
        XCTAssertNil(point.value)
        XCTAssertNil(point.breakdown)
    }

    func testEverySeriesAndIntervalOfTheSpec() {
        XCTAssertEqual(ChartSeries.allCases.map(\.rawValue), [
            "tx_count", "block_size", "active_addresses", "new_addresses", "transfers", "transfers_sent", "fees_median",
            "fees_total", "hashrate", "difficulty", "block_interval", "pool_share", "lookalikes", "lookalike_senders",
            "supply", "price_usd", "holder_share", "tx_per_min",
        ])
        XCTAssertEqual(ChartInterval.allCases.map(\.rawValue), ["minute", "hour", "day", "block", "week", "month"])
    }
}
