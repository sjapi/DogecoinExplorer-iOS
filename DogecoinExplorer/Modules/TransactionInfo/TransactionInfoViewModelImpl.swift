//
//  TransactionInfoViewModelImpl.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 21.07.2023.
//

import Foundation
import UIKit.UIApplication

final class TransactionInfoViewModelImpl: TransactionInfoViewModel {
    static let supportURL = URL(string: "https://github.com/sjapi/DogecoinExplorer-iOS")!

    private let transactionInfoModel: TransactionInfoModel
    /// The address the screen was opened from; nil from a search.
    private let viewedAddress: String?
    private let networkManager: NetworkManager

    let header: TransactionHeader
    private lazy var details: [TransactionDetailRow] = makeDetails()
    private let inputs: [TransactionEntryRow]
    private let outputs: [TransactionEntryRow]

    private var isLoadingAddress = false
    /// Cancels the request when the screen is closed.
    private let tasks = TaskBag()

    // MARK: - Init
    init(model: TransactionInfoModel, viewedAddress: String? = nil, networkManager: NetworkManager) {
        self.transactionInfoModel = model
        self.viewedAddress = viewedAddress
        self.networkManager = networkManager
        header = Self.makeHeader(model, viewedAddress: viewedAddress)
        inputs = (model.transaction.inputs ?? []).map {
            Self.makeEntry(address: $0.address, value: $0.value, isOutput: false, viewedAddress: viewedAddress)
        }
        outputs = (model.transaction.outputs ?? []).map {
            Self.makeEntry(address: $0.address, value: $0.value, isOutput: true, viewedAddress: viewedAddress)
        }
    }

    /// One DOGE in dollars when the transaction was made.
    var transactionPriceUSD: Decimal? {
        transactionInfoModel.transaction.price.flatMap { $0.currency == "USD" ? $0.value : nil }
    }

    // MARK: - Protocol Methods & Properties
    var observableViewState: Observable<TransactionInfoState> = .init(value: .initial)

    var numberOfSections: Int {
        TransactionInfoSection.allCases.count
    }

    func numberOfRows(in section: Int) -> Int {
        switch TransactionInfoSection(rawValue: section) {
        case .header: return 1
        case .details: return details.count
        case .inputs: return inputs.count
        case .outputs: return outputs.count
        case nil: return 0
        }
    }

    func title(for section: Int) -> String? {
        switch TransactionInfoSection(rawValue: section) {
        case .details: return "Details"
        case .inputs: return "Inputs (\(NetworkFormat.integer(inputs.count)))"
        case .outputs: return "Outputs (\(NetworkFormat.integer(outputs.count)))"
        case .header, nil: return nil
        }
    }

    func detailRow(at row: Int) -> TransactionDetailRow {
        details[row]
    }

    func entryRow(at indexPath: IndexPath) -> TransactionEntryRow {
        TransactionInfoSection(rawValue: indexPath.section) == .inputs ? inputs[indexPath.row] : outputs[indexPath.row]
    }

    func didTapCell(at indexPath: IndexPath) {
        switch TransactionInfoSection(rawValue: indexPath.section) {
        case .details:
            let row = details[indexPath.row]
            if row.kind == .block, row.isLink, let height = transactionInfoModel.transaction.blockHeight {
                observableViewState.value = .openBlock(id: "\(height)")
            }
        case .inputs, .outputs:
            let entry = entryRow(at: indexPath)
            if entry.isViewedAddress {
                observableViewState.value = .returnToViewedAddress
            } else if entry.canOpen {
                openAddress(at: indexPath)
            }
        case .header, nil:
            break
        }
    }

    func didTapCopyHash() {
        observableViewState.value = .copy(text: header.hash, message: "The hash was copied")
    }

    func copyAddress(at indexPath: IndexPath) {
        guard let address = entryRow(at: indexPath).address else { return }
        observableViewState.value = .copy(text: address, message: "The address was copied")
    }

    func openAddress(at indexPath: IndexPath) {
        guard let address = entryRow(at: indexPath).address, !isLoadingAddress else { return }
        isLoadingAddress = true
        observableViewState.value = .startLoader
        tasks.add(Task { [weak self, networkManager] in
            let result: Result<AddressInfoModel, Error>
            do {
                result = .success(try await networkManager.loadAddressInfo(for: address))
            } catch {
                result = .failure(error)
            }
            guard let self, !Task.isCancelled else { return }
            isLoadingAddress = false
            observableViewState.value = .finishLoader
            switch result {
            case .success(let model):
                observableViewState.value = .pushAddress(model: model)
            case .failure(let error):
                observableViewState.value = .message(text: (error as? NetworkError)?.description ?? "Something went wrong :/")
            }
        })
    }

    func didTapSupportView() {
        UIApplication.shared.open(Self.supportURL)
    }
}

// MARK: - Rows
private extension TransactionInfoViewModelImpl {
    static func makeHeader(_ model: TransactionInfoModel, viewedAddress: String?) -> TransactionHeader {
        let direction = model.direction(for: viewedAddress)
        let change = viewedAddress.map { model.balanceChange(for: $0) } ?? 0
        let title: String
        let amount: String
        let tone: TransactionHeader.Tone
        switch direction {
        case .received:
            (title, amount, tone) = ("Received", NetworkFormat.signedAmount(change), .received)
        case .sent:
            (title, amount, tone) = ("Sent", NetworkFormat.signedAmount(change), .sent)
        case .selfTransfer:
            (title, amount, tone) = ("Sent to yourself", NetworkFormat.signedAmount(change), .sent)
        case .unrelated:
            (title, amount, tone) = ("Transaction", model.transaction.outputsValue?.formatNumberString() ?? "...", .neutral)
        }

        let status = model.confirmationStatus
        let statusText: String
        switch status {
        case .pending:
            statusText = "Waiting for a block"
        case .confirming(let count):
            statusText = "\(count) of \(ConfirmationStatus.safeConfirmations) confirmations"
        case .confirmed(let count):
            let count = model.transaction.confirmations ?? count
            statusText = "\(NetworkFormat.integer(count)) confirmation\(count == 1 ? "" : "s")"
        }

        return TransactionHeader(title: title, amount: amount, tone: tone, status: status,
                                 statusText: statusText, hash: model.transaction.hash ?? "...")
    }

    func makeDetails() -> [TransactionDetailRow] {
        let model = transactionInfoModel
        let transaction = model.transaction
        var rows: [TransactionDetailRow] = []

        if let height = transaction.blockHeight {
            rows.append(.init(kind: .block, title: "Block", value: NetworkFormat.integer(height), isLink: true))
        } else {
            rows.append(.init(kind: .block, title: "Block", value: "Not in a block yet", isLink: false))
        }
        if let time = transaction.time {
            let title = model.confirmationStatus.isPending ? "First seen" : "Time"
            rows.append(.init(kind: .time, title: title, value: time.formatUnixTime(style: .dateTime), isLink: false))
        }
        let fee = transaction.fee.flatMap { Decimal(exactly: $0) }
        if let feeText = transaction.fee {
            rows.append(.init(kind: .fee, title: "Fee", value: feeText.formatNumberString() + usdLine(for: feeText), isLink: false))
        }
        if let fee, let size = transaction.size, size > 0 {
            let koinuPerByte = NSDecimalNumber(decimal: fee * 100_000_000 / Decimal(size)).doubleValue
            rows.append(.init(kind: .feeRate, title: "Fee rate", value: NetworkFormat.feeRate(koinuPerByte: koinuPerByte), isLink: false))
        }
        if let size = transaction.size {
            rows.append(.init(kind: .size, title: "Size", value: NetworkFormat.bytes(size), isLink: false))
        }
        if let totalOut = transaction.outputsValue {
            rows.append(.init(kind: .totalOut, title: "Total out", value: totalOut.formatNumberString() + usdLine(for: totalOut), isLink: false))
        }
        return rows
    }

    static func makeEntry(address: String?, value: String?, isOutput: Bool, viewedAddress: String?) -> TransactionEntryRow {
        let isViewed = address != nil && address == viewedAddress
        let noAddress = isOutput ? "No address (data or script)" : "No address (newly mined coins)"
        let amount = value?.formatNumberString() ?? "..."
        // the whole address is read aloud, copied from the menu and one tap away
        let label = [isOutput ? "To" : "From", address ?? noAddress, amount, isViewed ? "this address" : nil]
            .compactMap { $0 }
            .joined(separator: ", ")
        return TransactionEntryRow(address: address, addressText: address?.shortAddress ?? noAddress, amount: amount,
                                   isViewedAddress: isViewed, canOpen: address != nil,
                                   accessibilityLabel: label)
    }
}
