//
//  TransactionFilter.swift
//  DogecoinExplorer
//
//  Which of the loaded transactions the address screen lists.
//

import Foundation

enum TransactionFilter: Int, CaseIterable {
    case all, received, sent, pending

    var title: String {
        "\(self)".capitalized
    }

    /// Received and sent follow the sign of the change, the way the rows show it.
    func matches(_ model: TransactionInfoModel, address: String) -> Bool {
        switch self {
        case .all: return true
        case .received: return model.balanceChange(for: address) >= 0
        case .sent: return model.balanceChange(for: address) < 0
        case .pending: return model.confirmationStatus.isPending
        }
    }

    /// The list title when nothing loaded matches.
    var emptyTitle: String {
        self == .all ? "No transactions yet" : "No \("\(self)") transactions loaded"
    }
}

extension ConfirmationStatus {
    /// The tag of a row in a list: "Pending", "3/6 confirmations", nothing once safe.
    var badge: String? {
        switch self {
        case .pending: return "Pending"
        case .confirming(let count): return "\(count)/\(Self.safeConfirmations) confirmations"
        case .confirmed: return nil
        }
    }
}
