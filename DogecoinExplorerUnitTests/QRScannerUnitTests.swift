//
//  QRScannerUnitTests.swift
//  DogecoinExplorerUnitTests
//

import AVFoundation
import XCTest
@testable import DogecoinExplorer

/// A camera whose availability and permission each test chooses.
private final class ScannerFakeCamera: CameraAccess, @unchecked Sendable {
    var isCameraAvailable = true
    var authorizationStatus: AVAuthorizationStatus = .authorized
    var grantsAccess = true
    private(set) var requests = 0

    func requestAccess() async -> Bool {
        requests += 1
        return grantsAccess
    }
}

@MainActor
private func scannerTestSubviews(of view: UIView) -> [UIView] {
    view.subviews + view.subviews.flatMap { scannerTestSubviews(of: $0) }
}

@MainActor
final class QRScannerUnitTests: XCTestCase {
    private let address = TestData.address

    // MARK: - Parsing
    func testPlainAddress() {
        XCTAssertEqual(DogecoinURI.address(from: address), address)
        XCTAssertEqual(DogecoinURI.address(from: "  \(address)\n"), address)
    }

    func testDogecoinURIWithoutAndWithParameters() {
        XCTAssertEqual(DogecoinURI.address(from: "dogecoin:\(address)"), address)
        XCTAssertEqual(DogecoinURI.address(from: "dogecoin:\(address)?amount=12.5&label=Shop"), address)
        XCTAssertEqual(DogecoinURI.address(from: "DOGECOIN:\(address)?amount=1"), address)
        XCTAssertEqual(DogecoinURI.address(from: "dogecoin://\(address)?amount=1"), address)
    }

    func testAnythingElseIsNoAddress() {
        XCTAssertNil(DogecoinURI.address(from: "bitcoin:1BoatSLRHtKNngkdXEeobR76b53LETtpyT"))
        XCTAssertNil(DogecoinURI.address(from: "https://dogechain.com"))
        XCTAssertNil(DogecoinURI.address(from: "dogecoin:"))
        XCTAssertNil(DogecoinURI.address(from: String(address.dropLast()) + "M"), "a bad checksum")
    }

    // MARK: - View model
    private func states(of camera: ScannerFakeCamera) async -> (QRScannerViewModelImpl, StateRecorder<QRScannerViewState>) {
        let sut = QRScannerViewModelImpl(camera: camera)
        let recorder = StateRecorder(sut.observableViewState)
        sut.start()
        await waitUntil { recorder.states.contains { if case .initial = $0 { false } else { true } } }
        return (sut, recorder)
    }

    func testNoCameraSaysSo() async {
        let camera = ScannerFakeCamera()
        camera.isCameraAvailable = false
        let (_, recorder) = await states(of: camera)

        guard case .unavailable(let message) = recorder.states.last else { return XCTFail("\(recorder.states)") }
        XCTAssertEqual(message, "This device has no camera. Type or paste the address in the search field instead.")
    }

    func testAllowedCameraScans() async {
        let (_, recorder) = await states(of: ScannerFakeCamera())
        guard case .scanning = recorder.states.last else { return XCTFail("\(recorder.states)") }
    }

    func testDeniedCameraPointsToSettings() async {
        let camera = ScannerFakeCamera()
        camera.authorizationStatus = .denied
        let (_, recorder) = await states(of: camera)

        guard case .denied(let message) = recorder.states.last else { return XCTFail("\(recorder.states)") }
        XCTAssertEqual(message, "Camera access is off. Allow it in Settings to scan QR codes.")
        XCTAssertEqual(camera.requests, 0)
    }

    func testFirstUseAsksAndRespectsTheAnswer() async {
        let camera = ScannerFakeCamera()
        camera.authorizationStatus = .notDetermined
        camera.grantsAccess = false
        let (_, recorder) = await states(of: camera)

        XCTAssertEqual(camera.requests, 1)
        guard case .denied = recorder.states.last else { return XCTFail("\(recorder.states)") }
    }

    func testScannedAddressIsFoundOnce() async {
        let (sut, recorder) = await states(of: ScannerFakeCamera())

        sut.didScan(code: "dogecoin:\(address)?amount=3")
        sut.didScan(code: address)

        let found = recorder.states.compactMap { if case .found(let text) = $0 { text } else { nil } }
        XCTAssertEqual(found, [address])
    }

    func testOtherCodeIsExplainedOnceAndScanningGoesOn() async {
        let (sut, recorder) = await states(of: ScannerFakeCamera())

        sut.didScan(code: "https://example.com")
        sut.didScan(code: "https://example.com")

        let invalid = recorder.states.filter { if case .invalidCode = $0 { true } else { false } }
        XCTAssertEqual(invalid.count, 1)
        sut.didScan(code: address)
        guard case .found = recorder.states.last else { return XCTFail("\(recorder.states)") }
    }

    // MARK: - Screen
    func testUnavailableScreenShowsTheMessageAndAClose() async throws {
        let camera = ScannerFakeCamera()
        camera.isCameraAvailable = false
        let viewModel = QRScannerViewModelImpl(camera: camera)
        let viewController = QRScannerViewController(viewModel: viewModel)
        _ = UINavigationController(rootViewController: viewController)
        viewController.loadViewIfNeeded()
        viewModel.start()
        await waitUntil { if case .unavailable = viewModel.observableViewState.value { true } else { false } }

        let texts = scannerTestSubviews(of: viewController.view).compactMap { $0 as? UILabel }.filter { !$0.isHidden }.compactMap(\.text)
        XCTAssertTrue(texts.contains { $0.hasPrefix("This device has no camera") })
        XCTAssertEqual(viewController.navigationItem.leftBarButtonItem?.accessibilityLabel, "Close")
    }

    func testMainScreenHasAScanButton() throws {
        let viewController = MainViewController(viewModel: ScannerMainViewModelMock())
        viewController.loadViewIfNeeded()
        let button = try XCTUnwrap(scannerTestSubviews(of: viewController.view).compactMap { $0 as? UIButton }
            .first { $0.accessibilityLabel == "Scan QR code" })
        XCTAssertNotNil(button.configuration?.image)
    }

    func testAppExplainsTheCameraUse() {
        let text = Bundle(for: CoreDataStorageManager.self).object(forInfoDictionaryKey: "NSCameraUsageDescription") as? String
        XCTAssertFalse(text?.isEmpty ?? true)
    }
}

@MainActor
private final class ScannerMainViewModelMock: MainViewModel {
    var observableViewState: Observable<MainViewState> = .init(value: .initial)
    var trackedAddresses: [(address: String, name: String)] = []
    func viewWillAppear() {}
    func deleteAddress(at indexPath: IndexPath) -> Bool { true }
    func renameAddress(at indexPath: IndexPath, newName: String?) {}
    func didTapSearchButton(text: String?) {}
    func didSelectAddress(at indexPath: IndexPath) {}
    func openAddress(_ address: String) {}
}
