//
//  PortfolioWidgetView.swift
//  DogecoinExplorer
//
//  Shared with the widget extension.
//

import SwiftUI
import WidgetKit

/// The total of the tracked addresses; the medium size lists the largest ones.
struct PortfolioWidgetView: View {
    static let families: [WidgetFamily] = [.systemSmall, .systemMedium, .accessoryRectangular, .accessoryCircular]
    static let link = DeepLink.portfolio
    /// Rows the medium size has room for.
    static let mediumRows = 3

    let entry: PortfolioEntry
    let family: WidgetFamily

    var body: some View {
        content
            .containerBackground(for: .widget) { WidgetStyle.containerBackground(for: family) }
            .widgetURL(Self.link.url)
    }

    /// "152K", "1.23M": the total in the circle of the Lock Screen.
    static func compact(_ value: Decimal) -> String {
        NSDecimalNumber(decimal: value).doubleValue.formatted(
            .number.notation(.compactName).precision(.significantDigits(1...3)).locale(Locale(identifier: "en_US_POSIX"))
        )
    }

    @ViewBuilder private var content: some View {
        switch entry.content {
        case .empty:
            message("Track an address in the app", systemImage: "plus.circle")
        case .failed:
            message("Could not load the balances", systemImage: "exclamationmark.arrow.circlepath")
        case .loaded(let portfolio):
            loaded(portfolio)
        }
    }

    @ViewBuilder private func loaded(_ portfolio: PortfolioEntry.Portfolio) -> some View {
        switch family {
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing: 0) {
                    Text("DOGE").font(WidgetStyle.font(.caption)).widgetAccentable()
                    Text(Self.compact(portfolio.totalDoge))
                        .font(WidgetStyle.font(.footnote))
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                }
                .padding(4)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(portfolio.accessibilityLabel)
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 0) {
                Text("Portfolio").font(WidgetStyle.font(.caption)).widgetAccentable()
                Text(portfolio.dogeText).font(WidgetStyle.font(.body)).lineLimit(1).minimumScaleFactor(0.5)
                if let usd = portfolio.usdText {
                    Text(usd).font(WidgetStyle.font(.caption)).lineLimit(1).minimumScaleFactor(0.6)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(portfolio.accessibilityLabel)
        case .systemMedium:
            HStack(spacing: R.Spacing.medium) {
                total(portfolio)
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(portfolio.rows.prefix(Self.mediumRows)) { row in
                        Link(destination: row.link.url) { rowView(row) }
                    }
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        default:
            total(portfolio)
        }
    }

    private func total(_ portfolio: PortfolioEntry.Portfolio) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Portfolio")
                .font(WidgetStyle.font(.footnote))
                .foregroundStyle(WidgetStyle.secondary)
            Spacer(minLength: 0)
            Text(portfolio.dogeText)
                .font(WidgetStyle.font(.headline))
                .foregroundStyle(WidgetStyle.accent)
                .lineLimit(2)
                .minimumScaleFactor(0.5)
            if let usd = portfolio.usdText {
                Text(usd)
                    .font(WidgetStyle.font(.footnote))
                    .foregroundStyle(WidgetStyle.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            Text(addressCount(portfolio))
                .font(WidgetStyle.font(.caption))
                .foregroundStyle(WidgetStyle.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(portfolio.accessibilityLabel)
    }

    private func addressCount(_ portfolio: PortfolioEntry.Portfolio) -> String {
        let count = portfolio.rows.count
        let text = "\(count) \(count == 1 ? "address" : "addresses")"
        return portfolio.missing == 0 ? text : "\(text), \(portfolio.missing) not loaded"
    }

    private func rowView(_ row: PortfolioEntry.Row) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(row.title)
                .font(WidgetStyle.font(.caption))
                .foregroundStyle(WidgetStyle.secondary)
                .lineLimit(1)
            Text(row.balanceText)
                .font(WidgetStyle.font(.footnote))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(row.title): \(row.balanceText)")
    }

    private func message(_ text: String, systemImage: String) -> some View {
        let icon = Image(systemName: systemImage)
            .font(.system(size: family == .accessoryCircular ? 22 : 20))
            .foregroundStyle(WidgetStyle.accent)
            .widgetAccentable()
            .accessibilityHidden(true)
        let label = Text(text)
            .font(WidgetStyle.font(family == .accessoryRectangular ? .caption : .footnote))
            .foregroundStyle(family.isAccessory ? .primary : WidgetStyle.secondary)
            .lineLimit(3)
            .minimumScaleFactor(0.7)
        return Group {
            switch family {
            case .accessoryCircular:
                ZStack {
                    AccessoryWidgetBackground()
                    icon
                }
            case .accessoryRectangular:
                HStack(spacing: 6) {
                    icon
                    label
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            default:
                VStack(alignment: .leading, spacing: 4) {
                    icon
                    label
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
    }
}

extension WidgetFamily {
    /// A Lock Screen family.
    var isAccessory: Bool {
        [.accessoryCircular, .accessoryRectangular, .accessoryInline].contains(self)
    }
}
