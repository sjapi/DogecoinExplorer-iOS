//
//  TransactionScreenViewModelUnitTests.swift
//  DogecoinExplorerUnitTests
//

import XCTest
@testable import DogecoinExplorer

@MainActor
final class TransactionScreenViewModelUnitTests: XCTestCase {
    private let me = TestData.address
    private let other = TestData.other
    private var network: FakeNetworkManager!

    override func setUp() async throws {
        try await super.setUp()
        network = FakeNetworkManager()
    }

    /// The real transaction ca4696…: D7Jeq… pays 0,02 DOGE to DH5ya… and the rest to DMMZ1….
    private func realTransaction() throws -> TransactionInfoModel {
        try JSONDecoder().decode(TransactionResponseModel.self, from: Data(DogeChainFixtures.transaction.utf8)).data
    }

    private func pendingTransaction() throws -> TransactionInfoModel {
        try JSONDecoder().decode(TransactionResponseModel.self, from: Data(DogeChainFixtures.file("v3-tx-pending").utf8)).data
    }

    private func makeViewModel(_ model: TransactionInfoModel, viewedAddress: String?) -> TransactionInfoViewModelImpl {
        TransactionInfoViewModelImpl(model: model, viewedAddress: viewedAddress, networkManager: network)
    }

    private func detail(_ kind: TransactionDetailRow.Kind, in sut: TransactionInfoViewModelImpl) -> TransactionDetailRow? {
        let section = TransactionInfoSection.details.rawValue
        return (0..<sut.numberOfRows(in: section)).map { sut.detailRow(at: $0) }.first { $0.kind == kind }
    }

    private func entries(_ section: TransactionInfoSection, in sut: TransactionInfoViewModelImpl) -> [TransactionEntryRow] {
        (0..<sut.numberOfRows(in: section.rawValue)).map { sut.entryRow(at: IndexPath(row: $0, section: section.rawValue)) }
    }

    // MARK: - Entries
    func testEntriesShowAShortAddressAndReadTheWholeOne() throws {
        let sut = makeViewModel(try realTransaction(), viewedAddress: nil)
        let output = try XCTUnwrap(entries(.outputs, in: sut).last)

        XCTAssertEqual(output.addressText, "DH5yai…R3mr7L")
        XCTAssertEqual(output.address, DogeChainFixtures.address)
        XCTAssertTrue(output.accessibilityLabel.contains(DogeChainFixtures.address))
    }

    // MARK: - Header
    func testHeaderOfAReceivedTransaction() throws {
        let sut = makeViewModel(try realTransaction(), viewedAddress: DogeChainFixtures.address)

        XCTAssertEqual(sut.header.title, "Received")
        XCTAssertEqual(sut.header.amount, "+0,02 DOGE")
        XCTAssertEqual(sut.header.tone, .received)
        XCTAssertEqual(sut.header.status, .confirmed(7472))
        XCTAssertEqual(sut.header.statusText, "7 472 confirmations")
        XCTAssertEqual(sut.header.hash, DogeChainFixtures.hash)
    }

    func testHeaderOfASentTransactionShowsTheNetAmount() throws {
        let sut = makeViewModel(try realTransaction(), viewedAddress: "D7JeqAsJ9Vie3VnpticCJ2N9s2RJQQjgiG")

        XCTAssertEqual(sut.header.title, "Sent")
        XCTAssertEqual(sut.header.amount, "-15,31 DOGE")
        XCTAssertEqual(sut.header.tone, .sent)
    }

    func testHeaderOfASelfTransferShowsTheFee() {
        let tx = TestData.transaction("t", confirmations: 2, inputs: [(me, "10")], outputs: [(me, "9.99")])
        let sut = makeViewModel(tx, viewedAddress: me)

        XCTAssertEqual(sut.header.title, "Sent to yourself")
        XCTAssertEqual(sut.header.amount, "-0,01 DOGE")
        XCTAssertEqual(sut.header.statusText, "2 of 6 confirmations")
    }

    func testHeaderWithoutAnAddressShowsTheTotalMoved() throws {
        let sut = makeViewModel(try realTransaction(), viewedAddress: nil)

        XCTAssertEqual(sut.header.title, "Transaction")
        XCTAssertEqual(sut.header.amount, "15,31 DOGE")
        XCTAssertEqual(sut.header.tone, .neutral)
    }

    func testPendingHeaderAndDetails() throws {
        let sut = makeViewModel(try pendingTransaction(), viewedAddress: "DN8gtMhX4FbJtoY8Wcw2MVjkQijdwZRWaV")

        XCTAssertEqual(sut.header.title, "Sent")
        XCTAssertEqual(sut.header.status, .pending)
        XCTAssertEqual(sut.header.statusText, "Waiting for a block")
        let block = try XCTUnwrap(detail(.block, in: sut))
        XCTAssertEqual(block.value, "Not in a block yet")
        XCTAssertFalse(block.isLink)
        XCTAssertEqual(detail(.time, in: sut)?.title, "First seen")
    }

    // MARK: - Details
    func testDetails() throws {
        let sut = makeViewModel(try realTransaction(), viewedAddress: DogeChainFixtures.address)

        let block = try XCTUnwrap(detail(.block, in: sut))
        XCTAssertEqual(block.value, "6 477 647")
        XCTAssertTrue(block.isLink)
        XCTAssertEqual(detail(.time, in: sut)?.title, "Time")
        XCTAssertEqual(detail(.fee, in: sut)?.value, "0,00226 DOGE\n≈ 0,0001 USD at the time")
        // 226 000 koinu / 225 bytes = 1 004,4 koinu a byte = 0,010044 DOGE/kB
        XCTAssertEqual(detail(.feeRate, in: sut)?.value, "0,01 DOGE/kB")
        XCTAssertEqual(detail(.size, in: sut)?.value, "225 bytes")
    }

    func testTappingTheBlockOpensIt() throws {
        let sut = makeViewModel(try realTransaction(), viewedAddress: nil)
        let recorder = StateRecorder(sut.observableViewState)
        let section = TransactionInfoSection.details.rawValue
        let row = try XCTUnwrap((0..<sut.numberOfRows(in: section)).first { sut.detailRow(at: $0).kind == .block })

        sut.didTapCell(at: IndexPath(row: row, section: section))

        guard case .openBlock(let id) = recorder.states.last else { return XCTFail("no block opened: \(recorder.states)") }
        XCTAssertEqual(id, "6477647")
    }

    // MARK: - Inputs and outputs
    func testEntriesOfTheViewedAddressAreHighlighted() throws {
        let sut = makeViewModel(try realTransaction(), viewedAddress: DogeChainFixtures.address)

        let outputs = entries(.outputs, in: sut)
        XCTAssertEqual(outputs.map(\.isViewedAddress), [false, true])
        XCTAssertEqual(outputs.map(\.canOpen), [true, true])
        XCTAssertEqual(outputs[1].amount, "0,02 DOGE")
        XCTAssertEqual(entries(.inputs, in: sut).map(\.isViewedAddress), [false])
        XCTAssertEqual(sut.title(for: TransactionInfoSection.outputs.rawValue), "Outputs (2)")
        XCTAssertEqual(sut.title(for: TransactionInfoSection.inputs.rawValue), "Inputs (1)")
    }

    func testTappingAnotherAddressOpensIt() async throws {
        let sut = makeViewModel(try realTransaction(), viewedAddress: DogeChainFixtures.address)
        let recorder = StateRecorder(sut.observableViewState)
        var requested: [String] = []
        network.summary = { address in requested.append(address); return TestData.summary(balance: "1", total: 0) }

        sut.didTapCell(at: IndexPath(row: 0, section: TransactionInfoSection.inputs.rawValue))
        await waitUntil { recorder.states.contains { if case .pushAddress = $0 { true } else { false } } }

        XCTAssertEqual(requested, ["D7JeqAsJ9Vie3VnpticCJ2N9s2RJQQjgiG"])
        guard case .pushAddress(let model) = recorder.states.last(where: { if case .pushAddress = $0 { true } else { false } }) else { return }
        XCTAssertEqual(model.address, "D7JeqAsJ9Vie3VnpticCJ2N9s2RJQQjgiG")
        XCTAssertTrue(recorder.states.contains { if case .startLoader = $0 { true } else { false } })
        XCTAssertTrue(recorder.states.contains { if case .finishLoader = $0 { true } else { false } })
    }

    func testTappingTheViewedAddressGoesBackToItWithoutLoading() throws {
        let sut = makeViewModel(try realTransaction(), viewedAddress: DogeChainFixtures.address)
        let recorder = StateRecorder(sut.observableViewState)
        var requested: [String] = []
        network.summary = { address in requested.append(address); return TestData.summary(balance: "1", total: 0) }

        sut.didTapCell(at: IndexPath(row: 1, section: TransactionInfoSection.outputs.rawValue))

        guard case .returnToViewedAddress = recorder.states.last else { return XCTFail("did not go back: \(recorder.states)") }
        XCTAssertEqual(requested, [])
    }

    func testCopyingAnAddressStaysAvailable() throws {
        let sut = makeViewModel(try realTransaction(), viewedAddress: DogeChainFixtures.address)
        let recorder = StateRecorder(sut.observableViewState)

        sut.copyAddress(at: IndexPath(row: 1, section: TransactionInfoSection.outputs.rawValue))

        guard case .copy(let text, _) = recorder.states.last else { return XCTFail("not copied: \(recorder.states)") }
        XCTAssertEqual(text, DogeChainFixtures.address)
    }

    func testFailedAddressShowsAMessage() async throws {
        let sut = makeViewModel(try realTransaction(), viewedAddress: nil)
        let recorder = StateRecorder(sut.observableViewState)
        network.summary = { _ in throw NetworkError.noConnection }

        sut.openAddress(at: IndexPath(row: 0, section: TransactionInfoSection.outputs.rawValue))
        await waitUntil { recorder.states.contains { if case .message = $0 { true } else { false } } }

        guard case .message(let text) = recorder.states.last(where: { if case .message = $0 { true } else { false } }) else { return }
        XCTAssertEqual(text, "No internet connection")
    }

    func testCopyHash() throws {
        let sut = makeViewModel(try realTransaction(), viewedAddress: nil)
        let recorder = StateRecorder(sut.observableViewState)

        sut.didTapCopyHash()

        guard case .copy(let text, let message) = recorder.states.last else { return XCTFail("not copied") }
        XCTAssertEqual(text, DogeChainFixtures.hash)
        XCTAssertEqual(message, "The hash was copied")
    }
}
