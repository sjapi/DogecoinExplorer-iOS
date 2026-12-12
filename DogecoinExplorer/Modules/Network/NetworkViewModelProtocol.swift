//
//  NetworkViewModelProtocol.swift
//  DogecoinExplorer
//

import Foundation

/// The Network tab: latest blocks, mempool, fees, hashrate and supply.
@MainActor
protocol NetworkViewModel {
    var observableViewState: Observable<NetworkViewState> { get }

    var title: String { get }

    /// The summary card first, then mempool, fees and supply; a card whose numbers could not be loaded is left out.
    var cards: [NetworkCard] { get }

    /// The newest blocks, newest first.
    var blocks: [LatestBlockRow] { get }

    /// Loads everything once: `.loading`, then `.loaded` or `.failed`.
    func viewDidLoad()

    /// Starts the automatic refresh while the screen is visible.
    func viewWillAppear()

    /// Stops the automatic refresh.
    func viewDidDisappear()

    /// Pull to refresh: ends with `.endRefreshing`, after `.loaded` or a `.message`.
    func refresh()

    func didSelectBlock(at index: Int)

    func didTapRichList()

    func didTapCharts()
}
