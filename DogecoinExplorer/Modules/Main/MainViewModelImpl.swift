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

    private var loadTask: Task<Void, Never>?
    private let tasks = TaskBag()
    
    // MARK: - Init
    init(networkManager: NetworkManager, storageManager: StorageManager) {
        self.networkManager = networkManager
        self.storageManager = storageManager
    }
    
    // MARK: - Protocol Methods & Properties
    var observableViewState: Observable<MainViewState> = .init(value: .initial)
    
    var trackedAddresses: [(address: String, name: String)] {
        storageManager.trackedAddresses.map { ($0.address.shorten(prefix: 5, suffix: 5), $0.name) }
    }

    func viewWillAppear() {
        observableViewState.value = storageManager.trackedAddresses.isEmpty ? .emptyList : .filledList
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
        if storageManager.trackedAddresses.isEmpty {
            observableViewState.value = .emptyList
        }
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
        
        guard let address = text?.trimmingCharacters(in: .whitespacesAndNewlines),
              DogecoinAddress.isValid(address) else {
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
        guard loadTask == nil else { return }
        observableViewState.value = .startLoader

        loadTask = Task { [weak self, networkManager] in
            let result: Result<AddressInfoModel, Error>
            do {
                result = .success(try await networkManager.loadAddressInfo(for: address))
            } catch {
                result = .failure(error)
            }
            guard let self else { return }
            self.loadTask = nil
            switch result {
            case .success(let model):
                self.observableViewState.value = .push(model: model)
            case .failure(let error):
                self.observableViewState.value = .message(text: (error as? NetworkError)?.description ?? "Something went wrong :(")
            }
            self.observableViewState.value = .finishLoader
        }
        tasks.add(loadTask!)
    }
}
