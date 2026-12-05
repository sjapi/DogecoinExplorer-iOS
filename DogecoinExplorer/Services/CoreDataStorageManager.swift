//
//  CoreDataManager.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 22.04.2023.
//

import CoreData
import os

struct TrackedAddress: Equatable {
    let address: String
    let name: String
}

/// Tracked addresses. Writes throw when they could not be saved, so callers never report a change that is lost.
@MainActor
protocol StorageManager: AnyObject {
    /// Newest first.
    var trackedAddresses: [TrackedAddress] { get }

    /// Adds the address, or renames it if it is already tracked.
    func addNewAddress(address: String, name: String) throws

    func deleteAddress(_ addressToDelete: String) throws

    func renameAddress(_ addressToRename: String, newName: String) throws

    func getName(for address: String) -> String?
}

/// Keeps the tracked addresses in Core Data. A handful of rows, so all work happens on the
/// main-queue `viewContext`, on the main actor.
@MainActor
final class CoreDataStorageManager {
    static let shared = CoreDataStorageManager(container: makeContainer())

    private static let logger = Logger(subsystem: "DogecoinExplorer", category: "CoreData")

    /// One model for every container: Core Data cannot tell entities of two loaded copies apart.
    private static let model: NSManagedObjectModel = {
        guard let url = Bundle(for: CoreDataStorageManager.self).url(forResource: "AddressesTrackingDataModel", withExtension: "momd"),
              let model = NSManagedObjectModel(contentsOf: url) else {
            fatalError("AddressesTrackingDataModel is missing from the app bundle")
        }
        return model
    }()
    
    private let container: NSPersistentContainer

    private var context: NSManagedObjectContext {
        container.viewContext
    }

    init(container: NSPersistentContainer) {
        self.container = container
    }

    /// Loads the store, migrating older model versions. A store that cannot be opened is
    /// recreated, and if that fails too the addresses live in memory until the next launch:
    /// the app keeps working instead of crashing on every start.
    static func makeContainer(storeURL: URL? = nil, inMemory: Bool = false) -> NSPersistentContainer {
        let container = NSPersistentContainer(name: "AddressesTrackingDataModel", managedObjectModel: model)
        let description = container.persistentStoreDescriptions.first ?? NSPersistentStoreDescription()
        if inMemory {
            description.url = URL(fileURLWithPath: "/dev/null")
        } else if let storeURL {
            description.url = storeURL
        }
        container.persistentStoreDescriptions = [description]

        if let error = loadStores(container) {
            logger.error("Cannot open the store, recreating it: \(error.localizedDescription, privacy: .public)")
            if let url = description.url, !inMemory {
                try? container.persistentStoreCoordinator.destroyPersistentStore(at: url, type: .sqlite)
            }
            if let error = loadStores(container) {
                logger.error("Cannot recreate the store, using memory: \(error.localizedDescription, privacy: .public)")
                description.url = URL(fileURLWithPath: "/dev/null")
                container.persistentStoreDescriptions = [description]
                _ = loadStores(container)
            }
        }
        return container
    }

    private static func loadStores(_ container: NSPersistentContainer) -> Error? {
        var loadError: Error?
        container.loadPersistentStores { _, error in
            loadError = error
        }
        return loadError
    }

    private func entities(for address: String) throws -> [TrackedAddressEntity] {
        let request = TrackedAddressEntity.fetchRequest()
        request.predicate = NSPredicate(format: "address == %@", address)
        return try context.fetch(request)
    }

    private func save() throws {
        guard context.hasChanges else { return }
        do {
            try context.save()
        } catch {
            context.rollback()
            Self.logger.error("Save failed: \(error.localizedDescription, privacy: .public)")
            throw error
        }
    }
}

// MARK: - Storage Manager
extension CoreDataStorageManager: StorageManager {
    var trackedAddresses: [TrackedAddress] {
        let request = TrackedAddressEntity.fetchRequest()
        // rows from before model version 2 have no date: they are the oldest and go last
        request.sortDescriptors = [NSSortDescriptor(key: "createdAt", ascending: false)]
        let entities = (try? context.fetch(request)) ?? []
        return entities.compactMap { entity in
            guard let address = entity.address else { return nil }
            return TrackedAddress(address: address, name: entity.name ?? "")
        }
    }

    func addNewAddress(address: String, name: String) throws {
        let existing = try entities(for: address)
        let entity = existing.first ?? TrackedAddressEntity(context: context)
        existing.dropFirst().forEach(context.delete)
        entity.address = address
        entity.name = name
        entity.createdAt = entity.createdAt ?? Date()
        try save()
    }

    func deleteAddress(_ addressToDelete: String) throws {
        try entities(for: addressToDelete).forEach(context.delete)
        try save()
    }

    func renameAddress(_ addressToRename: String, newName: String) throws {
        try entities(for: addressToRename).forEach { $0.name = newName }
        try save()
    }

    func getName(for address: String) -> String? {
        (try? entities(for: address))?.first?.name
    }
}
