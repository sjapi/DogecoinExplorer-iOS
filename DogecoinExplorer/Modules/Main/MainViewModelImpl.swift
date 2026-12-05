//
//  MainViewModelImpl.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 14.04.2023.
//

import Foundation
import UIKit.UIApplication

final class MainViewModelImpl: MainViewModel {
    private let internetConnectionObserver = InternetConnectionObserver.shared
    private let networkManager: NetworkManager
    private let storageManager: StorageManager
    
    // MARK: - Init
    init(networkManager: NetworkManager, storageManager: StorageManager) {
        self.networkManager = networkManager
        self.storageManager = storageManager
    }
    
    // MARK: - Protocol Methods & Properties
    var observableViewState: Observable<MainViewState> = .init(value: .initial)
    
    var trackedAddresses: [(address: String, name: String)] {
        let addresses = storageManager.trackedAddresses
        
        observableViewState.value = addresses.count == 0 ? .emptyList : .filledList
        
        return addresses.map { ($0.address.shorten(prefix: 5, suffix: 5), $0.name) }
        
    }
    
    func deleteAddress(at indexPath: IndexPath) -> Bool {
        let addressToDelete = storageManager.trackedAddresses[indexPath.row].address
        do {
            try storageManager.deleteAddress(addressToDelete)
        } catch {
            observableViewState.value = .message(text: "Could not save the change")
            return false
        }
        observableViewState.value = .message(text: "The address was successfully deleted")
        return true
    }
    
    func renameAddress(at indexPath: IndexPath, newName: String?) {
        guard let newName, !newName.isEmpty else { return }
        let addressToRename = storageManager.trackedAddresses[indexPath.row].address
        do {
            try storageManager.renameAddress(addressToRename, newName: newName)
            observableViewState.value = .message(text: "The address was successfully renamed")
        } catch {
            observableViewState.value = .message(text: "Could not save the change")
        }
    }
    
    func didTapSearchButton(text: String?) {
        guard internetConnectionObserver.isReachable else {
            observableViewState.value = .message(text: "No internet connection")
            return
        }
        
        guard let address = text?.trimmingCharacters(in: .whitespaces), address.count == 34 else {
            observableViewState.value = .message(text: "Invalid address format")
            return
        }
        
        self.loadInfo(for: address)
    }
    
    func didSelectAddress(at indexPath: IndexPath) {
        guard internetConnectionObserver.isReachable else {
            observableViewState.value = .message(text: "No internet connection")
            return
        }
        
        let address = storageManager.trackedAddresses[indexPath.row].address
        self.loadInfo(for: address)
    }
}

// MARK: - Private Methods
private extension MainViewModelImpl {
    func loadInfo(for address: String) {
        observableViewState.value = .startLoader
        Task { @MainActor in
            defer {
                observableViewState.value = .finishLoader
            }
            
            do {
                let balanceModel = try await networkManager.loadBalance(for: address)
                async let transactionsCountModel = networkManager.loadTransactionsCount(for: address)
                async let firstTransactionsPage = networkManager.loadDetailedTransactionsPage(for: address, page: 1)
                
                let addressInfoModel = try await AddressInfoModel(
                    address: address,
                    balanceModel: balanceModel,
                    transactionsCountModel: transactionsCountModel,
                    loadedTransactions: firstTransactionsPage
                )
                
                observableViewState.value = .push(model: addressInfoModel)
                
            } catch let error as NetworkError {
                observableViewState.value = .message(text: error.description)
            } catch _ {
                observableViewState.value = .message(text: "Something went wrong :(")
            }
        }
    }
}
