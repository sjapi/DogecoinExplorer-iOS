//
//  TransactionStatus.swift
//  DogecoinExplorer
//
//  What a transaction means for one address, and how settled it is.
//

import Foundation

/// Which way a transaction moved DOGE for an address.
enum TransactionDirection: Equatable {
    /// The address is only among the outputs.
    case received
    /// The address paid someone else (its change may come back to it).
    case sent
    /// The address paid only itself: it lost just the fee.
    case selfTransfer
    /// The address is not in the transaction, or there is no address.
    case unrelated
}

/// How settled a transaction is: 6 confirmations is the usual "safe" mark.
enum ConfirmationStatus: Equatable {
    /// In the mempool, not in a block yet.
    case pending
    /// In a block, 1 to 5 confirmations.
    case confirming(Int)
    /// 6 confirmations or more.
    case confirmed(Int)

    static let safeConfirmations = 6

    init(confirmations: Int) {
        switch confirmations {
        case ..<1: self = .pending
        case ..<Self.safeConfirmations: self = .confirming(confirmations)
        default: self = .confirmed(confirmations)
        }
    }

    var isPending: Bool { self == .pending }

    /// 0 in the mempool, 1 from 6 confirmations.
    var progress: Float {
        switch self {
        case .pending: return 0
        case .confirming(let count): return Float(count) / Float(Self.safeConfirmations)
        case .confirmed: return 1
        }
    }
}

extension TransactionInfoModel {
    func direction(for address: String?) -> TransactionDirection {
        guard let address else { return .unrelated }
        let outputs = transaction.outputs ?? []
        let spends = (transaction.inputs ?? []).contains { $0.address == address }
        let receives = outputs.contains { $0.address == address }
        switch (spends, receives) {
        case (false, false): return .unrelated
        case (false, true): return .received
        case (true, _): return outputs.allSatisfy { $0.address == address } ? .selfTransfer : .sent
        }
    }

    var confirmationStatus: ConfirmationStatus {
        if let confirmations = transaction.confirmations {
            return ConfirmationStatus(confirmations: confirmations)
        }
        // no count: mined if it names its block
        let isMined = transaction.blockHeight != nil || transaction.blockHash != nil
        return isMined ? .confirmed(ConfirmationStatus.safeConfirmations) : .pending
    }
}
