//
//  WidgetSnapshotPublisher.swift
//  DogecoinExplorer
//

import os
import WidgetKit

/// Shares the tracked addresses with the widgets: on launch and after every change of the list.
@MainActor
enum WidgetSnapshotPublisher {
    private static let logger = Logger(subsystem: "DogecoinExplorer", category: "Widgets")

    /// Saves the list and reloads the widgets, unless they already have this list.
    static func publish(_ addresses: [TrackedAddress], store: WidgetSnapshotStore = .shared,
                        reload: () -> Void = { WidgetCenter.shared.reloadAllTimelines() }) {
        let snapshot = WidgetSnapshot(addresses: addresses.enumerated().map { order, tracked in
            .init(address: tracked.address, name: tracked.name, order: order)
        })
        guard store.fileURL != nil, store.load() != snapshot else { return }
        do {
            try store.save(snapshot)
        } catch {
            logger.error("Cannot save the widget snapshot: \(error.localizedDescription, privacy: .public)")
            return
        }
        reload()
    }
}
