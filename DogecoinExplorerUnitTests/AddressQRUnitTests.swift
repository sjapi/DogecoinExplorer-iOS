//
//  AddressQRUnitTests.swift
//  DogecoinExplorerUnitTests
//

import XCTest
@testable import DogecoinExplorer

@MainActor
private func qrTestSubviews(of view: UIView) -> [UIView] {
    view.subviews + view.subviews.flatMap { qrTestSubviews(of: $0) }
}

@MainActor
final class AddressQRUnitTests: XCTestCase {
    // MARK: - Generator
    func testQRCodeOfAnAddressIsASharpSquare() throws {
        let image = try XCTUnwrap(QRCodeGenerator.image(for: TestData.address, side: 240))
        XCTAssertEqual(image.size.width, image.size.height)
        XCTAssertGreaterThanOrEqual(image.size.width * image.scale, 240)
        XCTAssertNotNil(image.cgImage, "rendered to pixels, so it shares and scales sharply")
    }

    func testNothingToEncodeGivesNoImage() {
        XCTAssertNil(QRCodeGenerator.image(for: "", side: 240))
    }

    // MARK: - View model
    func testCopyAndShareTheAddress() {
        let sut = AddressQRViewModelImpl(address: TestData.address)
        let recorder = StateRecorder(sut.observableViewState)
        XCTAssertEqual(sut.address, TestData.address)
        XCTAssertNotNil(sut.qrImage(side: 200))

        sut.didTapCopy()
        guard case .copy(let text) = recorder.states.last else { return XCTFail("not copied") }
        XCTAssertEqual(text, TestData.address)

        sut.didTapShare()
        guard case .share(let items) = recorder.states.last else { return XCTFail("not shared") }
        XCTAssertEqual(items.first as? String, TestData.address)
        XCTAssertTrue(items.contains { $0 is UIImage })
    }

    // MARK: - Screen
    func testSheetShowsTheCodeTheAddressAndAccessibleButtons() throws {
        let viewController = AddressQRViewController(viewModel: AddressQRViewModelImpl(address: TestData.address))
        viewController.loadViewIfNeeded()
        viewController.view.frame = CGRect(x: 0, y: 0, width: 390, height: 700)
        viewController.view.layoutIfNeeded()
        let views = qrTestSubviews(of: viewController.view)

        let imageView = try XCTUnwrap(views.compactMap { $0 as? UIImageView }.first { $0.accessibilityLabel == "QR code of the address" })
        XCTAssertNotNil(imageView.image)
        XCTAssertTrue(views.compactMap { $0 as? UILabel }.contains { $0.text == TestData.address && $0.adjustsFontForContentSizeCategory })
        let buttons = views.compactMap { $0 as? UIButton }.compactMap(\.accessibilityLabel)
        XCTAssertTrue(buttons.contains("Copy address"))
        XCTAssertTrue(buttons.contains("Share address"))
        // an explorer shows any address, not only one to be paid to
        let title = try XCTUnwrap(views.compactMap { $0 as? UILabel }.first { $0.accessibilityTraits.contains(.header) })
        XCTAssertEqual(title.text, "Address QR")
    }

    func testAddressScreenHasAQRButton() {
        let model = AddressInfoModel(address: TestData.address, summary: TestData.summary(balance: "1", total: 0),
                                     page: 1, loadedTransactions: [])
        let viewModel = AddressInfoViewModelImpl(networkManager: FakeNetworkManager(), storageManager: FakeStorageManager(), model: model)
        let viewController = AddressInfoViewController(viewModel: viewModel)
        _ = UINavigationController(rootViewController: viewController)
        viewController.loadViewIfNeeded()

        let items = viewController.navigationItem.rightBarButtonItems ?? []
        XCTAssertTrue(items.contains { $0.accessibilityLabel == "Show QR code" })
    }
}
