//
//  MainViewModelProtocol.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 21.07.2023.
//

import Foundation

@MainActor
protocol MainViewModel {
    var observableViewState: Observable<MainViewState> { get }
    
    var trackedAddresses: [(address: String, name: String)] { get }
    
    func viewWillAppear()
    
    /// False when the address could not be deleted: the row stays.
    func deleteAddress(at indexPath: IndexPath) -> Bool
    
    func renameAddress(at indexPath: IndexPath, newName: String?)
    
    func didTapSearchButton(text: String?)
    
    /// Searches for what the pasteboard holds, or says that it holds nothing.
    func didTapPaste(text: String?)
    
    func didSelectAddress(at indexPath: IndexPath)

    /// Loads and shows an address, as a search for it would (a widget link).
    func openAddress(_ address: String)
}

extension MainViewModel {
    func didTapPaste(text: String?) {
        didTapSearchButton(text: text)
    }
}
