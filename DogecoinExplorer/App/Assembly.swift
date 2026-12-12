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

    /// The root of the window: the Addresses and Network tabs.
    static func setupRootModule() -> UIViewController {
        MainTabBarController(tabs: [
            .init(title: "Addresses", systemImage: "list.bullet.rectangle", rootViewController: setupMainModule()),
            .init(title: "Network", systemImage: "cube", rootViewController: setupNetworkModule()),
        ])
    }
    
    static func setupMainModule() -> UIViewController {
        let networkManager = GabrielNetworkManager.shared
        let storageManager = InMemoryStorageManager.shared
        
        let viewModel = MainViewModelImpl(
            networkManager: networkManager,
            storageManager: storageManager
        )
        
        let portfolioViewModel = PortfolioViewModelImpl(
            networkManager: networkManager,
            storageManager: storageManager,
            priceService: CachedPriceService.shared
        )
        
        let view = MainViewController(viewModel: viewModel, portfolioViewModel: portfolioViewModel)
       
        return view
    }
    
    static func setupAddressInfoModule(model: AddressInfoModel) -> UIViewController {
        let networkManager = GabrielNetworkManager.shared
        let storageMananger = InMemoryStorageManager.shared
        
        let viewModel = AddressInfoViewModelImpl(
            networkManager: networkManager,
            storageManager: storageMananger,
            model: model,
            priceService: CachedPriceService.shared
        )
        
        let view = AddressInfoViewController(viewModel: viewModel)
        
        return view
    }
    
    /// `viewedAddress`: the address the transaction was opened from, to tell received from sent.
    static func setupTransactionInfoModule(model: TransactionInfoModel, viewedAddress: String? = nil) -> UIViewController {
        let viewModel = TransactionInfoViewModelImpl(
            model: model,
            viewedAddress: viewedAddress,
            networkManager: GabrielNetworkManager.shared
        )
        let view = TransactionInfoViewController(viewModel: viewModel)
        return view
    }

    static func setupNetworkModule() -> UIViewController {
        let viewModel = NetworkViewModelImpl(networkManager: GabrielNetworkManager.shared)
        return NetworkViewController(viewModel: viewModel)
    }

    static func setupRichListModule() -> UIViewController {
        let viewModel = RichListViewModelImpl(networkManager: GabrielNetworkManager.shared)
        return RichListViewController(viewModel: viewModel)
    }

    /// The DOGE price and network charts (Swift Charts).
    static func setupChartsModule() -> UIViewController {
        let viewModel = ChartsViewModelImpl(networkManager: GabrielNetworkManager.shared)
        return ChartsViewController(viewModel: viewModel)
    }

    /// A sheet with the QR code of `address`, to copy or share it.
    static func setupAddressQRModule(address: String) -> UIViewController {
        let view = AddressQRViewController(viewModel: AddressQRViewModelImpl(address: address))
        view.modalPresentationStyle = .pageSheet
        view.sheetPresentationController?.detents = [.large()]
        view.sheetPresentationController?.prefersGrabberVisible = true
        return view
    }

    /// The camera QR scanner, full screen; `onFound` gets the address after it closes.
    static func setupQRScannerModule(onFound: @escaping (String) -> Void) -> UIViewController {
        let view = QRScannerViewController(viewModel: QRScannerViewModelImpl(camera: SystemCameraAccess()))
        view.onFound = onFound
        let navigationController = UINavigationController(rootViewController: view)
        navigationController.navigationBar.titleTextAttributes = [.font: UIFont.dogeSans(style: .body)]
        navigationController.modalPresentationStyle = .fullScreen
        return navigationController
    }

    /// `id`: a block height ("6000000") or hash.
    static func setupBlockModule(id: String) -> UIViewController {
        let viewModel = BlockViewModelImpl(blockID: id, networkManager: GabrielNetworkManager.shared)
        return BlockViewController(viewModel: viewModel)
    }

    /// A block found by search, shown without loading it again.
    static func setupBlockModule(block: BlockModel) -> UIViewController {
        let viewModel = BlockViewModelImpl(block: block, networkManager: GabrielNetworkManager.shared)
        return BlockViewController(viewModel: viewModel)
    }
}
