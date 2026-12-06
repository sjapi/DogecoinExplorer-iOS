//
//  BlockViewModelImpl.swift
//  DogecoinExplorer
//

import Foundation

final class BlockViewModelImpl: BlockViewModel {
    private let networkManager: NetworkManager

    /// `blockID`: a height ("6000000") or a block hash.
    init(blockID: String, networkManager: NetworkManager) {
        self.blockID = blockID
        self.networkManager = networkManager
    }

    var observableViewState: Observable<BlockViewState> = .init(value: .initial)

    let blockID: String

    var title: String {
        let id = blockID.count > 20 ? blockID.shorten(prefix: 6, suffix: 6) : blockID
        return "Block \(id)"
    }

    func viewDidLoad() {}
}
