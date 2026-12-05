//
//  InMemoryStorageManager.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 21.07.2023.
//

import Foundation

/// A cache in front of the persistent storage: changes the cache only after the storage saved the change.
final class InMemoryStorageManager: StorageManager {
    static let shared = InMemoryStorageManager()
    
    private let storageManager: StorageManager
    
    private var inMemoryStorage: [TrackedAddress] = []
    
    private var needUpdateInMemoryStorage: Bool = true
    
    // MARK: - Init
    init(storageManager: StorageManager = CoreDataStorageManager.shared) {
        self.storageManager = storageManager
    }
    
    // MARK: - Storage Manager Protocol
    var trackedAddresses: [TrackedAddress] {
        if needUpdateInMemoryStorage {
            inMemoryStorage = storageManager.trackedAddresses
            needUpdateInMemoryStorage = false
        }
        return inMemoryStorage
    }
    
    func addNewAddress(address: String, name: String) throws {
        try storageManager.addNewAddress(address: address, name: name)
        inMemoryStorage.removeAll { $0.address == address }
        inMemoryStorage.insert(TrackedAddress(address: address, name: name), at: 0)
    }
    
    func deleteAddress(_ addressToDelete: String) throws {
        try storageManager.deleteAddress(addressToDelete)
        inMemoryStorage.removeAll { $0.address == addressToDelete }
    }
    
    func renameAddress(_ addressToRename: String, newName: String) throws {
        try storageManager.renameAddress(addressToRename, newName: newName)
        inMemoryStorage = inMemoryStorage.map {
            $0.address == addressToRename ? TrackedAddress(address: addressToRename, name: newName) : $0
        }
    }
    
    func getName(for address: String) -> String? {
        inMemoryStorage.first { $0.address == address }?.name
    }
}
