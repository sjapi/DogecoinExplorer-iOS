//
//  AddressQRViewModelImpl.swift
//  DogecoinExplorer
//

import UIKit

final class AddressQRViewModelImpl: AddressQRViewModel {
    let address: String

    init(address: String) {
        self.address = address
    }

    var observableViewState: Observable<AddressQRViewState> = .init(value: .initial)

    /// The plain address: every wallet reads it.
    func qrImage(side: CGFloat) -> UIImage? {
        QRCodeGenerator.image(for: address, side: side)
    }

    func didTapCopy() {
        observableViewState.value = .copy(text: address)
    }

    func didTapShare() {
        var items: [Any] = [address]
        if let image = qrImage(side: 600) {
            items.append(image)
        }
        observableViewState.value = .share(items: items)
    }
}
