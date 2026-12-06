//
//  NetworkViewModelImpl.swift
//  DogecoinExplorer
//

import Foundation

final class NetworkViewModelImpl: NetworkViewModel {
    private let networkManager: NetworkManager

    init(networkManager: NetworkManager) {
        self.networkManager = networkManager
    }

    var observableViewState: Observable<NetworkViewState> = .init(value: .initial)

    let title = "Network"

    func viewDidLoad() {}
}
