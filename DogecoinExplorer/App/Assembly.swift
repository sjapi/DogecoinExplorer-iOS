//
//  ModuleBuilder.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 14.04.2023.
//

import UIKit

@MainActor
final class Assembly {
    private init() {}
    
    static func setupMainModule() -> UIViewController {
        let networkManager = GabrielNetworkManager.shared
        let storageManager = InMemoryStorageManager.shared
        
        let viewModel = MainViewModelImpl(
            networkManager: networkManager,
            storageManager: storageManager
        )
        
        let view = MainViewController(viewModel: viewModel)
       
        return view
    }
    
    static func setupAddressInfoModule(model: AddressInfoModel) -> UIViewController {
        let networkManager = GabrielNetworkManager.shared
        let storageMananger = InMemoryStorageManager.shared
        
        let viewModel = AddressInfoViewModelImpl(
            networkManager: networkManager,
            storageManager: storageMananger,
            model: model
        )
        
        let view = AddressInfoViewController(viewModel: viewModel)
        
        return view
    }
    
    static func setupTransactionInfoModule(model: TransactionInfoModel) -> UIViewController {
        let viewModel = TransactionInfoViewModelImpl(model: model)
        let view = TransactionInfoViewController(viewModel: viewModel)
        return view
    }
}
