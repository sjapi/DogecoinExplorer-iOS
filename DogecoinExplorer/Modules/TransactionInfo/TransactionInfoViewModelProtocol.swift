//
//  TransactionInfoViewModelProtocol.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 21.07.2023.
//

import Foundation

@MainActor
protocol TransactionInfoViewModel {
    var observableViewState: Observable<TransactionInfoState> { get }

    var header: TransactionHeader { get }

    var numberOfSections: Int { get }

    func numberOfRows(in section: Int) -> Int

    func title(for section: Int) -> String?

    /// A row of `TransactionInfoSection.details`.
    func detailRow(at row: Int) -> TransactionDetailRow

    /// A row of `TransactionInfoSection.inputs` or `.outputs`.
    func entryRow(at indexPath: IndexPath) -> TransactionEntryRow

    /// Opens the block or another address, or copies the viewed address.
    func didTapCell(at indexPath: IndexPath)

    func didTapCopyHash()

    func copyAddress(at indexPath: IndexPath)

    func openAddress(at indexPath: IndexPath)

    func didTapSupportView()
}
