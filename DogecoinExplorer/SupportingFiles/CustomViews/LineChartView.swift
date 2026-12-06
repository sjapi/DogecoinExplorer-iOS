//
//  LineChartView.swift
//  DogecoinExplorer
//
//  A Swift Charts line in the app's style: accent line on black, DogeSans, tap or drag to read a point.
//

import SwiftUI
import Charts
import Accessibility

/// One point of a line chart, with its texts ready for the screen and VoiceOver.
struct LineChartPoint: Equatable, Sendable {
    let date: Date
    /// What is drawn.
    let value: Double
    /// What is read: "1 234,56 DOGE".
    let valueText: String
    let dateText: String
}

/// The points of a line chart, oldest first.
struct LineChartData: Equatable, Sendable {
    enum Style: Sendable {
        case line
        /// The value holds until the next point, like a balance.
        case step
    }

    /// What the values are: "Balance", "Price".
    let title: String
    let points: [LineChartPoint]
    var style: Style = .line

    /// A line needs two points.
    var canBeDrawn: Bool { points.count >= 2 }

    /// The point closest in time to `date`: a drag between two points reads the nearer one.
    func point(nearest date: Date) -> LineChartPoint? {
        points.min { abs($0.date.timeIntervalSince(date)) < abs($1.date.timeIntervalSince(date)) }
    }

    /// A short axis label that still tells close values apart: "62.24K", not "62K" four times.
    static func axisText(for value: Double) -> String {
        value.formatted(.number.notation(.compactName).precision(.significantDigits(1...4)))
    }

    /// What VoiceOver says about the whole chart.
    var summary: String {
        guard let first = points.first, let last = points.last,
              let lowest = points.min(by: { $0.value < $1.value }),
              let highest = points.max(by: { $0.value < $1.value }) else { return "No data" }
        return "From \(first.dateText) to \(last.dateText): lowest \(lowest.valueText), highest \(highest.valueText), last \(last.valueText)"
    }

    /// The audio graph and the chart details of VoiceOver.
    func makeChartDescriptor() -> AXChartDescriptor {
        let times = points.map { $0.date.timeIntervalSince1970 }
        let values = points.map(\.value)
        let xRange = (times.min() ?? 0)...(times.max() ?? 1)
        let yRange = (values.min() ?? 0)...(values.max() ?? 1)
        let texts = Dictionary(points.map { ($0.date.timeIntervalSince1970, $0.dateText) }) { first, _ in first }

        let xAxis = AXNumericDataAxisDescriptor(title: "Date", range: xRange, gridlinePositions: []) { time in
            texts[time] ?? Date(timeIntervalSince1970: time).formatted(date: .abbreviated, time: .omitted)
        }
        let yAxis = AXNumericDataAxisDescriptor(title: title, range: yRange, gridlinePositions: []) { value in
            LineChartData.axisText(for: value)
        }
        let series = AXDataSeriesDescriptor(name: title, isContinuous: true, dataPoints: points.map {
            AXDataPoint(x: $0.date.timeIntervalSince1970, y: $0.value, label: "\($0.dateText): \($0.valueText)")
        })
        return AXChartDescriptor(title: title, summary: summary, xAxis: xAxis, yAxis: yAxis, additionalAxes: [],
                                 series: [series])
    }
}

private struct LineChartDescriptor: AXChartDescriptorRepresentable {
    let data: LineChartData

    func makeChartDescriptor() -> AXChartDescriptor {
        data.makeChartDescriptor()
    }
}

/// The value of the touched point (the last one otherwise) above the line.
struct LineChartView: View {
    /// The one accent of a chart: its line and the point on it.
    static let lineColor = R.Colors.accent
    /// The value read off the line is white, like every amount.
    static let valueColor = UIColor.white

    let data: LineChartData

    @State private var selectedDate: Date?

    private var selected: LineChartPoint? {
        selectedDate.flatMap { data.point(nearest: $0) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: R.Spacing.small) {
            if let shown = selected ?? data.points.last {
                VStack(alignment: .leading, spacing: 2) {
                    Text(shown.valueText)
                        .font(.dogeSans(.headline))
                        .foregroundStyle(Color(Self.valueColor))
                    Text(shown.dateText)
                        .font(.dogeSans(.footnote))
                        .foregroundStyle(Color(R.Colors.lightGray))
                }
                .accessibilityElement(children: .combine)
            }

            Chart {
                ForEach(Array(data.points.enumerated()), id: \.offset) { _, point in
                    LineMark(x: .value("Date", point.date), y: .value(data.title, point.value))
                        .interpolationMethod(data.style == .step ? .stepEnd : .linear)
                        .foregroundStyle(Color(Self.lineColor))
                        .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                        .accessibilityLabel(point.dateText)
                        .accessibilityValue(point.valueText)
                }
                if let selected {
                    RuleMark(x: .value("Date", selected.date))
                        .foregroundStyle(Color(R.Colors.lightGray).opacity(0.6))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
                    PointMark(x: .value("Date", selected.date), y: .value(data.title, selected.value))
                        .foregroundStyle(Color(Self.lineColor))
                        .symbolSize(70)
                }
            }
            .chartXSelection(value: $selectedDate)
            .chartYScale(domain: .automatic(includesZero: false))
            .chartXAxis {
                // three dates: a fourth gets cut at the edge with large text
                AxisMarks(values: .automatic(desiredCount: 3)) { _ in
                    AxisGridLine().foregroundStyle(Color(R.Colors.lightGray).opacity(0.2))
                    AxisValueLabel(collisionResolution: .greedy).font(.dogeSans(.caption2)).foregroundStyle(Color(R.Colors.lightGray))
                }
            }
            .chartYAxis {
                AxisMarks(values: .automatic(desiredCount: 4)) { value in
                    AxisGridLine().foregroundStyle(Color(R.Colors.lightGray).opacity(0.2))
                    AxisValueLabel {
                        if let number = value.as(Double.self) {
                            Text(LineChartData.axisText(for: number))
                        }
                    }
                    .font(.dogeSans(.caption2))
                    .foregroundStyle(Color(R.Colors.lightGray))
                }
            }
            .accessibilityLabel(data.title)
            .accessibilityChartDescriptor(LineChartDescriptor(data: data))
            .frame(minHeight: 200)
        }
    }
}

extension Font {
    /// DogeSans at the sizes of `UIFont.dogeSans(style:)`, growing with Dynamic Type.
    static func dogeSans(_ style: Font.TextStyle) -> Font {
        let size: CGFloat
        switch style {
        case .largeTitle: size = 25
        case .headline: size = 20
        case .footnote: size = 14
        case .caption, .caption2: size = 12
        default: size = 17
        }
        return .custom("DogeSans-Regular", size: size, relativeTo: style)
    }
}
