//
//  MainViewModelImpl.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 14.04.2023.
//

import Foundation

final class MainViewModelImpl: MainViewModel {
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
        storageManager.trackedAddresses.map { ($0.address.shortAddress, $0.name) }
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
        switch SearchQuery.parse(text) {
        case .success(let query):
            open(query)
        case .failure(let error):
            observableViewState.value = .message(text: error.message)
        }
    }

    func didTapPaste(text: String?) {
        guard let text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            observableViewState.value = .message(text: "Nothing to paste: copy an address first")
            return
        }
        didTapSearchButton(text: text)
    }

    func didSelectAddress(at indexPath: IndexPath) {
        open(.address(storageManager.trackedAddresses[indexPath.row].address))
    }

    func openAddress(_ address: String) {
        open(.address(address))
    }
}

// MARK: - Private Methods
private extension MainViewModelImpl {
    func open(_ query: SearchQuery) {
        guard loadTask == nil else { return }
        observableViewState.value = .startLoader

        loadTask = Task { [weak self, networkManager] in
            let result: Result<SearchDestination, SearchFailure>
            do throws(SearchFailure) {
                result = .success(try await SearchResolver(networkManager: networkManager).resolve(query))
            } catch {
                result = .failure(error)
            }
            guard let self else { return }
            self.loadTask = nil
            switch result {
            case .success(.address(let model)):
                self.observableViewState.value = .push(model: model)
            case .success(.transaction(let model)):
                self.observableViewState.value = .pushTransaction(model: model)
            case .success(.block(let model)):
                self.observableViewState.value = .pushBlock(model: model)
            case .failure(let failure):
                self.observableViewState.value = .message(text: failure.message)
            }
            self.observableViewState.value = .finishLoader
        }
        tasks.add(loadTask!)
    }
}
