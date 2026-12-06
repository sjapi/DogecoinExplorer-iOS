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

    func viewDidLoad()
}
