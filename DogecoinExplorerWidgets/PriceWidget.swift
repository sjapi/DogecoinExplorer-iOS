//
//  PriceWidget.swift
//  DogecoinExplorerWidgets
//

import SwiftUI
import WidgetKit

struct PriceWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "DogePrice", provider: PriceProvider()) { entry in
            PriceWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("DOGE price")
        .description("The DOGE price in US dollars and its last 24 hours.")
        .supportedFamilies(PriceWidgetView.families)
    }
}

private struct PriceWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PriceEntry

    var body: some View {
        PriceWidgetView(entry: entry, family: family)
    }
}

struct PriceProvider: TimelineProvider {
    func placeholder(in context: Context) -> PriceEntry {
        .sample(at: .now)
    }

    func getSnapshot(in context: Context, completion: @escaping @Sendable (PriceEntry) -> Void) {
        guard !context.isPreview else { return completion(.sample(at: .now)) }
        Task { completion(await WidgetTimeline.builder.priceEntry(at: .now)) }
    }

    func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<PriceEntry>) -> Void) {
        Task { completion(WidgetTimeline.timeline(with: await WidgetTimeline.builder.priceEntry(at: .now))) }
    }
}
