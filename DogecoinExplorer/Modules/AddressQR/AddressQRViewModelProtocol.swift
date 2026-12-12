//
//  AddressQRViewModelProtocol.swift
//  DogecoinExplorer
//

import UIKit

@MainActor
protocol AddressQRViewModel {
    var observableViewState: Observable<AddressQRViewState> { get }

    var address: String { get }

    func qrImage(side: CGFloat) -> UIImage?

    func didTapCopy()

    func didTapShare()
}
