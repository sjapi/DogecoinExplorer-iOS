//
//  RichListViewModelProtocol.swift
//  DogecoinExplorer
//

import Foundation

@MainActor
protocol RichListViewModel {
    var observableViewState: Observable<RichListViewState> { get }

    var title: String { get }

    /// What the list is and when it was counted; empty until the first page is in.
    var subtitle: String { get }

    /// Richest first.
    var rows: [RichListRow] { get }

    var allRowsLoaded: Bool { get }

    /// Loads the first page: `.loading`, then `.loaded` or `.failed`.
    func viewDidLoad()

    /// Appends the next page.
    func loadMore()

    /// Loads the address and pushes it.
    func didSelectRow(at index: Int)
}
