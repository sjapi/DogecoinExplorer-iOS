//
//  AddressInfoModel.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 20.07.2023.
//

import Foundation

/// What the address screen shows: the totals and the transactions loaded so far, in detail.
struct AddressInfoModel {
    let address: String
    let summary: AddressModel.Summary
    /// The page these transactions came from; lower than asked when the address has no more pages.
    let page: Int
    var loadedTransactions: [TransactionInfoModel]
}
