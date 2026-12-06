//
//  DogecoinExplorerWidgetsBundle.swift
//  DogecoinExplorerWidgets
//
//  The widgets of the app. Their views, entries and network code are the app's own files,
//  compiled into this extension too (see the target membership of DogecoinExplorer/Widgets).
//

import SwiftUI
import WidgetKit

@main
struct DogecoinExplorerWidgetsBundle: WidgetBundle {
    var body: some Widget {
        PriceWidget()
        PortfolioWidget()
    }
}

enum WidgetTimeline {
    /// How often the widgets ask for fresh data.
    static let refreshInterval: TimeInterval = 30 * 60

    static let builder = WidgetEntryBuilder(networkManager: GabrielNetworkManager.shared)

    static func timeline<Entry: TimelineEntry>(with entry: Entry) -> Timeline<Entry> {
        Timeline(entries: [entry], policy: .after(entry.date.addingTimeInterval(refreshInterval)))
    }
}
