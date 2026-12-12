//
//  AddressInfoViewState.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 21.07.2023.
//

import Foundation

enum AddressInfoViewState {
    case initial
    
    case becomeTracked(name: String)
    
    case becomeUntracked
    
    case startLoadTransactions
    
    case finishLoadTransactions
    
    case allTransactionsLoaded
    
    case refreshed
    
    /// `formattedBalanceUSD` is known.
    case priceLoaded
    
    case endRefreshing

    /// Another filter was picked: reload the list.
    case filtered
    
    case message(text: String)
    
    case push(model: TransactionInfoModel)
}
