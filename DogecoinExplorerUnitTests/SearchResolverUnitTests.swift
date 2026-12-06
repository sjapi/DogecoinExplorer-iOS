//
//  SearchResolverUnitTests.swift
//  DogecoinExplorerUnitTests
//

import XCTest
@testable import DogecoinExplorer

final class SearchResolverUnitTests: XCTestCase {
    private let txid = "ca46963830d638857a50acfaee60191d5ee4dddfd655265d81ee80369c2a2bbd"
    private var network: FakeNetworkManager!
    private var sut: SearchResolver!

    override func setUp() {
        super.setUp()
        network = FakeNetworkManager()
        sut = SearchResolver(networkManager: network)
    }

    private func failure(_ query: SearchQuery) async -> SearchFailure? {
        do {
            _ = try await sut.resolve(query)
            return nil
        } catch {
            return error
        }
    }

    func testAddressOpensTheAddress() async throws {
        guard case .address(let model) = try await sut.resolve(.address(TestData.address)) else { return XCTFail() }
        XCTAssertEqual(model.address, TestData.address)
    }

    func testHeightOpensTheBlock() async throws {
        network.block = { id in TestData.block(height: id == .height(5) ? 5 : 0) }

        guard case .block(let block) = try await sut.resolve(.block(.height(5))) else { return XCTFail() }
        XCTAssertEqual(block.height, 5)
    }

    func testHeightPastTheChainIsBlockNotFound() async {
        network.block = { _ in throw NetworkError.api(message: "height outside indexed chain") }

        let failure = await failure(.block(.height(99_999_999)))
        XCTAssertEqual(failure, .blockNotFound)
    }

    func testHashOfATransactionOpensTheTransaction() async throws {
        network.search = { _ in .transaction(self.txid) }
        network.transaction = { TestData.transaction($0) }

        guard case .transaction(let tx) = try await sut.resolve(.hash(txid)) else { return XCTFail() }
        XCTAssertEqual(tx.transaction.hash, txid)
    }

    func testHashOfABlockOpensTheBlock() async throws {
        network.search = { _ in .block(.hash(self.txid)) }
        network.block = { id in id == .hash(self.txid) ? TestData.block(height: 7) : TestData.block(height: 0) }

        guard case .block(let block) = try await sut.resolve(.hash(txid)) else { return XCTFail() }
        XCTAssertEqual(block.height, 7)
    }

    func testUnknownHashIsNothingFound() async {
        network.search = { _ in .none }

        let failure = await failure(.hash(txid))
        XCTAssertEqual(failure, .nothingFound)
    }

    func testTransactionThatCannotBeLoadedIsTransactionNotFound() async {
        network.search = { _ in .transaction(self.txid) }
        network.transaction = { _ in throw NetworkError.httpError(statusCode: 404) }

        let failure = await failure(.hash(txid))
        XCTAssertEqual(failure, .transactionNotFound)
    }

    func testOfflineSaysSo() async {
        network.search = { _ in throw NetworkError.noConnection }
        network.block = { _ in throw NetworkError.noConnection }

        let hashFailure = await failure(.hash(txid))
        let blockFailure = await failure(.block(.latest))
        XCTAssertEqual(hashFailure?.message, "No internet connection")
        XCTAssertEqual(blockFailure?.message, "No internet connection")
    }
}
