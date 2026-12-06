//
//  WidgetSnapshot.swift
//  DogecoinExplorer
//
//  Shared with the widget extension.
//

import Foundation
import os

/// The tracked addresses as the app last saved them for its widgets.
struct WidgetSnapshot: Codable, Equatable, Sendable {
    struct Address: Codable, Equatable, Sendable {
        let address: String
        let name: String
        /// The place in the app's list, 0 first (newest).
        let order: Int
    }

    let addresses: [Address]
}

/// Keeps the snapshot in a file of the App Group container, the one place the app and its widgets both read.
struct WidgetSnapshotStore: Sendable {
    static let appGroup = "group.sjapi.DogeExplorerApp-iOS"

    /// Nil file when the App Group is not provisioned: nothing is shared and the widgets show their empty state.
    static let shared = WidgetSnapshotStore(
        directory: FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup)
    )

    private static let logger = Logger(subsystem: "DogecoinExplorer", category: "Widgets")

    let fileURL: URL?

    init(directory: URL?) {
        fileURL = directory?.appending(path: "WidgetSnapshot.json")
        if directory == nil {
            Self.logger.notice("No App Group container: widgets get no tracked addresses")
        }
    }

    func save(_ snapshot: WidgetSnapshot) throws {
        guard let fileURL else { return }
        try JSONEncoder().encode(snapshot).write(to: fileURL, options: .atomic)
    }

    /// Nil before the first save, and for a file that cannot be read.
    func load() -> WidgetSnapshot? {
        guard let fileURL, let data = try? Data(contentsOf: fileURL) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }
}
