//
//  CoreDataManager.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 22.04.2023.
//

import CoreData

struct TrackedAddress: Equatable {
    let address: String
    let name: String
}

protocol StorageManager {
    /// Newest first.
    var trackedAddresses: [TrackedAddress] { get }
    
    func addNewAddress(address: String, name: String)
    
    func deleteAddress(_ addressToDelete: String)
    
    func renameAddress(_ addressToRename: String, newName: String)
    
    func getName(for address: String) -> String?
}

/// All work happens on the main-queue `viewContext`: a handful of rows, and the callers are on the main thread.
final class CoreDataStorageManager {
    static let shared = CoreDataStorageManager(container: makeContainer())

    /// One model for every container: Core Data cannot tell entities of two loaded copies apart.
    private static let model: NSManagedObjectModel = {
        guard let url = Bundle(for: CoreDataStorageManager.self).url(forResource: "AddressesTrackingDataModel", withExtension: "momd"),
              let model = NSManagedObjectModel(contentsOf: url) else {
            fatalError("AddressesTrackingDataModel is missing from the app bundle")
        }
        return model
    }()

    private let persistentContainer: NSPersistentContainer

    private var viewContext: NSManagedObjectContext {
        persistentContainer.viewContext
    }

    init(container: NSPersistentContainer) {
        self.persistentContainer = container
    }

    /// The app's store, or one in memory that tests can fill without touching the user's addresses.
    static func makeContainer(inMemory: Bool = false) -> NSPersistentContainer {
        let container = NSPersistentContainer(name: "AddressesTrackingDataModel", managedObjectModel: model)
        if inMemory {
            let description = NSPersistentStoreDescription(url: URL(fileURLWithPath: "/dev/null"))
            container.persistentStoreDescriptions = [description]
        }
        container.loadPersistentStores { _, error in
            if let error {
                fatalError(error.localizedDescription)
            }
        }
        return container
    }
    
    private func saveContext() {
        guard viewContext.hasChanges else { return }
        do {
            try viewContext.save()
        } catch let error as NSError {
            print("Error: \(error), \(error.userInfo)")
        }
    }
}

// MARK: - Address Tracking Service Methods
extension CoreDataStorageManager: StorageManager {
    var trackedAddresses: [TrackedAddress] {
        let fetchRequest = TrackedAddressEntity.fetchRequest()
        let entities = (try? viewContext.fetch(fetchRequest)) ?? []
        return entities
            .compactMap { entity in
                guard let address = entity.address else { return nil }
                return TrackedAddress(address: address, name: entity.name ?? "")
            }
            .reversed()
    }
    
    func addNewAddress(address: String, name: String) {
        let newAddressEntity = TrackedAddressEntity(context: viewContext)
        newAddressEntity.address = address
        newAddressEntity.name = name
        
        saveContext()
    }
    
    func deleteAddress(_ addressToDelete: String) {
        let fetchRequest = TrackedAddressEntity.fetchRequest()
        fetchRequest.predicate = NSPredicate(format: "address == %@", addressToDelete)
        guard let entitiesArray = try? viewContext.fetch(fetchRequest), !entitiesArray.isEmpty else { return }
        viewContext.delete(entitiesArray[0])
        
        saveContext()
    }
    
    func getName(for address: String) -> String? {
        let fetchRequest = TrackedAddressEntity.fetchRequest()
        fetchRequest.predicate = NSPredicate(format: "address == %@", address)
        guard let entitiesArray = try? viewContext.fetch(fetchRequest),
              !entitiesArray.isEmpty,
              let name = entitiesArray[0].name else { return nil }
        return name
    }
    
    func renameAddress(_ addressToRename: String, newName: String) {
        let fetchRequest = TrackedAddressEntity.fetchRequest()
        fetchRequest.predicate = NSPredicate(format: "address == %@", addressToRename)
        guard let entitiesArray = try? viewContext.fetch(fetchRequest), !entitiesArray.isEmpty else { return }
        entitiesArray[0].name = newName
        
        saveContext()
    }
}
