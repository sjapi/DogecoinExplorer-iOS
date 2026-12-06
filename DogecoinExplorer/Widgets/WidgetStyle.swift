//
//  WidgetStyle.swift
//  DogecoinExplorer
//
//  Shared with the widget extension: the app's colors and DogeSans in SwiftUI.
//

import Charts
import SwiftUI
import WidgetKit

enum WidgetStyle {
    static let background = Color(uiColor: R.Colors.background)
    static let card = Color(uiColor: R.Colors.elementBackground)
    static let secondary = Color(uiColor: R.Colors.lightGray)
    static let accent = Color(uiColor: R.Colors.accent)
    /// A rise, like an amount coming in.
    static let up = Color(uiColor: R.Colors.received)
    /// A fall, like an amount going out.
    static let down = Color(uiColor: R.Colors.sent)

    /// Black on the Home Screen; the Lock Screen draws its own.
    @ViewBuilder static func containerBackground(for family: WidgetFamily) -> some View {
        if family.isAccessory { Color.clear } else { background }
    }

    /// DogeSans at the app's sizes, growing with Dynamic Type.
    static func font(_ style: Font.TextStyle) -> Font {
        let size: CGFloat = switch style {
        case .largeTitle: 25
        case .headline: 20
        case .body: 17
        case .footnote: 14
        case .caption: 12
        default: 17
        }
        return .custom("DogeSans-Regular", size: size, relativeTo: style)
    }
}

/// The hourly prices as a line with a fading area under it, without axes.
struct Sparkline: View {
    let points: [Double]
    var lineWidth: CGFloat = 2

    var body: some View {
        let low = points.min() ?? 0
        let high = points.max() ?? 1
        let padding = (high - low) * 0.1
        let domain = (low - padding)...(high + padding == low - padding ? high + 1 : high + padding)
        Chart(Array(points.enumerated()), id: \.offset) { index, value in
            AreaMark(x: .value("Hour", index), yStart: .value("Low", domain.lowerBound), yEnd: .value("USD", value))
                .foregroundStyle(LinearGradient(colors: [WidgetStyle.accent.opacity(0.35), .clear],
                                                startPoint: .top, endPoint: .bottom))
                .interpolationMethod(.catmullRom)
            LineMark(x: .value("Hour", index), y: .value("USD", value))
                .foregroundStyle(WidgetStyle.accent)
                .lineStyle(StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .interpolationMethod(.catmullRom)
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartLegend(.hidden)
        .chartYScale(domain: domain)
        .chartXScale(domain: 0...max(points.count - 1, 1))
        .widgetAccentable()
        .accessibilityHidden(true)
    }
}
