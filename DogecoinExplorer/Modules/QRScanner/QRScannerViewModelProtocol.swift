//
//  QRScannerViewModelProtocol.swift
//  DogecoinExplorer
//

import Foundation

@MainActor
protocol QRScannerViewModel {
    var observableViewState: Observable<QRScannerViewState> { get }

    /// Checks the camera and its permission, asking the first time.
    func start()

    /// The text of a QR code the camera saw.
    func didScan(code: String)
}
