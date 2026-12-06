//
//  TransactionInfoState.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 25.07.2023.
//

import Foundation

enum TransactionInfoState {
    case initial

    /// Put `text` on the pasteboard and say `message`.
    case copy(text: String, message: String)

    /// `id`: the block height.
    case openBlock(id: String)

    /// An address is loading.
    case startLoader

    case finishLoader

    case pushAddress(model: AddressInfoModel)

    /// The address the transaction was opened from was tapped: its screen is the one before this.
    case returnToViewedAddress

    case message(text: String)
}

/// The parts of the transaction screen, top to bottom.
enum TransactionInfoSection: Int, CaseIterable {
    case header, details, inputs, outputs
}

/// The top card: what the transaction did and how settled it is.
struct TransactionHeader: Equatable {
    enum Tone: Equatable {
        case received, sent, neutral
    }

    /// "Received", "Sent", "Sent to yourself" or "Transaction".
    let title: String
    /// "+0,02 DOGE": the change of the viewed address, or the total moved.
    let amount: String
    let tone: Tone
    let status: ConfirmationStatus
    /// "Waiting for a block", "3 of 6 confirmations", "7 472 confirmations".
    let statusText: String
    let hash: String
}

/// One line of the details card.
struct TransactionDetailRow: Equatable {
    enum Kind: Equatable {
        case block, time, fee, feeRate, size, totalOut
    }

    let kind: Kind
    let title: String
    let value: String
    /// Opens another screen when tapped.
    let isLink: Bool
}

/// An input or output.
struct TransactionEntryRow: Equatable {
    /// Nil for a script without an address.
    let address: String?
    let addressText: String
    let amount: String
    /// The address the screen was opened from.
    let isViewedAddress: Bool
    /// Another address, which opens when tapped.
    let canOpen: Bool
    let accessibilityLabel: String
}
