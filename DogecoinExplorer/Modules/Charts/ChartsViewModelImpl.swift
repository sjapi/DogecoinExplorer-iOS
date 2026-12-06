//
//  ChartsViewModelImpl.swift
//  DogecoinExplorer
//

import Foundation

/// Network charts from v3/chart; each series and interval is loaded once a screen, the ranges cut it.
final class ChartsViewModelImpl: ChartsViewModel {
    private let networkManager: NetworkManager
    private let now: @Sendable () -> Date

    private struct Key: Hashable {
        let series: ChartSeries
        let interval: ChartInterval
    }

    private var cache: [Key: ChartModel] = [:]
    private var loadTask: Task<Void, Never>?
    private let tasks = TaskBag()

    private(set) var selectedMetric: ChartMetric = .price
    private(set) var selectedRange: ChartRange = .week

    init(networkManager: NetworkManager, now: @escaping @Sendable () -> Date = Date.init) {
        self.networkManager = networkManager
        self.now = now
    }

    var observableViewState: Observable<ChartsViewState> = .init(value: .loading)

    func viewDidLoad() {
        load()
    }

    func select(metric: ChartMetric) {
        selectedMetric = metric
        load()
    }

    func select(range: ChartRange) {
        selectedRange = range
        load()
    }

    func retry() {
        load()
    }
}

// MARK: - Private Methods
private extension ChartsViewModelImpl {
    func load() {
        loadTask?.cancel()
        let metric = selectedMetric
        let range = selectedRange
        let key = Key(series: metric.series, interval: range.interval)

        if let chart = cache[key] {
            show(chart, metric: metric, range: range)
            return
        }

        observableViewState.value = .loading
        loadTask = Task { [weak self, networkManager] in
            let result: Result<ChartModel, Error>
            do {
                result = .success(try await networkManager.loadChart(key.series, interval: key.interval))
            } catch {
                result = .failure(error)
            }
            guard let self, !Task.isCancelled else { return }
            switch result {
            case .success(let chart):
                self.cache[key] = chart
                self.show(chart, metric: metric, range: range)
            case .failure(let error):
                self.observableViewState.value = .failed((error as? NetworkError)?.description ?? "Could not load the chart")
            }
        }
        tasks.add(loadTask!)
    }

    func show(_ chart: ChartModel, metric: ChartMetric, range: ChartRange) {
        var points = chart.points.filter { $0.value != nil }
        if metric.isCount, let last = points.last, range.bucketEnd(after: last.time) > Int(now().timeIntervalSince1970) {
            points.removeLast()
        }
        if let window = range.window, let newest = points.last?.time {
            let start = newest - Int(window)
            points = points.filter { $0.time >= start }
        }
        guard let first = points.first else {
            observableViewState.value = .empty
            return
        }

        let data = LineChartData(title: metric.title, points: points.map { point in
            LineChartPoint(
                date: Date(timeIntervalSince1970: TimeInterval(point.time)),
                value: point.value ?? 0,
                valueText: metric.format(point.value ?? 0),
                dateText: range.dateText(for: point.time)
            )
        })
        observableViewState.value = .loaded(data, footnote: range.footnote(firstPoint: first.time))
    }
}
