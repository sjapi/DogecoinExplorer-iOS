//
//  QRScannerViewState.swift
//  DogecoinExplorer
//

import Foundation

enum QRScannerViewState {
    case initial

    /// The camera may run: show it and look for codes.
    case scanning

    /// No camera on this device.
    case unavailable(message: String)

    /// The camera is not allowed: offer Settings.
    case denied(message: String)

    /// A code that is not an address; scanning goes on.
    case invalidCode(message: String)

    /// Close and search for the address.
    case found(address: String)
}
