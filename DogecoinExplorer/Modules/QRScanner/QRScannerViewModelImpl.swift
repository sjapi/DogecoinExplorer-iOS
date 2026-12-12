//
//  QRScannerViewModelImpl.swift
//  DogecoinExplorer
//

import Foundation

final class QRScannerViewModelImpl: QRScannerViewModel {
    private let camera: CameraAccess
    private var isDone = false
    /// The camera sees the same code many times a second: say it is wrong only once.
    private var lastInvalidCode: String?
    private let tasks = TaskBag()

    init(camera: CameraAccess = SystemCameraAccess()) {
        self.camera = camera
    }

    var observableViewState: Observable<QRScannerViewState> = .init(value: .initial)

    func start() {
        guard camera.isCameraAvailable else {
            observableViewState.value = .unavailable(
                message: "This device has no camera. Type or paste the address in the search field instead.")
            return
        }
        switch camera.authorizationStatus {
        case .authorized:
            observableViewState.value = .scanning
        case .notDetermined:
            tasks.add(Task { [weak self, camera] in
                let granted = await camera.requestAccess()
                guard let self, !Task.isCancelled else { return }
                granted ? (observableViewState.value = .scanning) : showDenied()
            })
        default:
            showDenied()
        }
    }

    func didScan(code: String) {
        guard !isDone else { return }
        if let address = DogecoinURI.address(from: code) {
            isDone = true
            observableViewState.value = .found(address: address)
        } else if code != lastInvalidCode {
            lastInvalidCode = code
            observableViewState.value = .invalidCode(message: "This QR code is not a Dogecoin address")
        }
    }

    private func showDenied() {
        observableViewState.value = .denied(message: "Camera access is off. Allow it in Settings to scan QR codes.")
    }
}
