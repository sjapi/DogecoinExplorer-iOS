//
//  BlockViewModelProtocol.swift
//  DogecoinExplorer
//

import Foundation

/// One block, opened by height or hash.
@MainActor
protocol BlockViewModel {
    var observableViewState: Observable<BlockViewState> { get }

    /// The height or hash the screen was opened with.
    var blockID: String { get }

    var title: String { get }

    func viewDidLoad()
}
