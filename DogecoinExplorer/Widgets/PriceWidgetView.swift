//
//  PriceWidgetView.swift
//  DogecoinExplorer
//
//  Shared with the widget extension.
//

import SwiftUI
import WidgetKit

/// The DOGE price, its 24 hour change and the day's sparkline.
struct PriceWidgetView: View {
    static let families: [WidgetFamily] = [.systemSmall, .systemMedium, .accessoryInline, .accessoryRectangular]
    static let link = DeepLink.price

    let entry: PriceEntry
    let family: WidgetFamily

    var body: some View {
        content
            .containerBackground(for: .widget) { WidgetStyle.containerBackground(for: family) }
            .widgetURL(Self.link.url)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(entry.accessibilityLabel)
    }

    @ViewBuilder private var content: some View {
        switch family {
        case .accessoryInline:
            ViewThatFits(in: .horizontal) {
                Text(["DOGE \(entry.priceText)", entry.changeText].compactMap { $0 }.joined(separator: " "))
                Text("DOGE \(entry.priceText)")
            }
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 4) {
                    Text("DOGE").font(WidgetStyle.font(.caption)).widgetAccentable()
                    if let change = entry.changeText {
                        Text(change).font(WidgetStyle.font(.caption))
                    }
                }
                Text(entry.priceText)
                    .font(WidgetStyle.font(.body))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                if entry.points.count > 1 {
                    Sparkline(points: entry.points, lineWidth: 1.5)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        case .systemMedium:
            HStack(alignment: .top, spacing: R.Spacing.medium) {
                header
                    .frame(maxHeight: .infinity, alignment: .topLeading)
                chart
            }
        default:
            VStack(alignment: .leading, spacing: 6) {
                header
                chart
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("DOGE")
                .font(WidgetStyle.font(.footnote))
                .foregroundStyle(WidgetStyle.secondary)
            Text(entry.priceText)
                .font(WidgetStyle.font(.headline))
                .foregroundStyle(WidgetStyle.accent)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            if let change = entry.changeText {
                Text(change)
                    .font(WidgetStyle.font(.footnote))
                    .foregroundStyle(entry.isUp ? WidgetStyle.up : WidgetStyle.down)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            } else if entry.priceUSD == nil {
                Text("Price unavailable")
                    .font(WidgetStyle.font(.footnote))
                    .foregroundStyle(WidgetStyle.secondary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private var chart: some View {
        if entry.points.count > 1 {
            Sparkline(points: entry.points)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            Spacer(minLength: 0)
        }
    }
}
