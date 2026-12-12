//
//  PortfolioWidget.swift
//  DogecoinExplorerWidgets
//

import SwiftUI
import WidgetKit

struct PortfolioWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Portfolio", provider: PortfolioProvider()) { entry in
            PortfolioWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Portfolio")
        .description("The total of your tracked addresses in DOGE and US dollars.")
        .supportedFamilies(PortfolioWidgetView.families)
    }
}

private struct PortfolioWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PortfolioEntry

    var body: some View {
        PortfolioWidgetView(entry: entry, family: family)
    }
}

/// The addresses the app shared (`WidgetSnapshotStore`), with balances from the network.
struct PortfolioProvider: TimelineProvider {
    func placeholder(in context: Context) -> PortfolioEntry {
        .sample(at: .now)
    }

    func getSnapshot(in context: Context, completion: @escaping @Sendable (PortfolioEntry) -> Void) {
        guard !context.isPreview else { return completion(.sample(at: .now)) }
        Task { completion(await entry()) }
    }

    func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<PortfolioEntry>) -> Void) {
        Task { completion(WidgetTimeline.timeline(with: await entry())) }
    }

    private func entry() async -> PortfolioEntry {
        await WidgetTimeline.builder.portfolioEntry(snapshot: WidgetSnapshotStore.shared.load(), at: .now)
    }
}
