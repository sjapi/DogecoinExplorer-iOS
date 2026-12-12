//
//  ChartsViewState.swift
//  DogecoinExplorer
//

import Foundation

enum ChartsViewState: Equatable {
    case loading

    /// `footnote`: what one point stands for, over which period.
    case loaded(LineChartData, footnote: String)

    /// The API has no points for this choice.
    case empty

    case failed(String)
}
