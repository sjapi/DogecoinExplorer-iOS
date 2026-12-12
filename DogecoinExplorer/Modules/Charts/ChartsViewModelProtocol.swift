//
//  ChartsViewModelProtocol.swift
//  DogecoinExplorer
//

import Foundation

@MainActor
protocol ChartsViewModel: AnyObject {
    var observableViewState: Observable<ChartsViewState> { get }

    var selectedMetric: ChartMetric { get }

    var selectedRange: ChartRange { get }

    func viewDidLoad()

    func select(metric: ChartMetric)

    func select(range: ChartRange)

    /// Loads the current choice again after a failure.
    func retry()
}
