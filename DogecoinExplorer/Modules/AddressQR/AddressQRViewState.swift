//
//  AddressQRViewState.swift
//  DogecoinExplorer
//

import Foundation

enum AddressQRViewState {
    case initial

    /// Put the address on the pasteboard.
    case copy(text: String)

    /// Open the share sheet with these items.
    case share(items: [Any])
}
