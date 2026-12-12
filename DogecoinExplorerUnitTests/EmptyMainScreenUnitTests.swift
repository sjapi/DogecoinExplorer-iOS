//
//  EmptyMainScreenUnitTests.swift
//  DogecoinExplorerUnitTests
//
//  Without tracked addresses the main screen says what tracking is and offers two ways to start.
//

import XCTest
@testable import DogecoinExplorer

private final class EmptyMainViewModelSpy: MainViewModel {
    var observableViewState: Observable<MainViewState> = .init(value: .initial)
    var trackedAddresses: [(address: String, name: String)] = []
    var pasted: [String?] = []
    func viewWillAppear() {}
    func deleteAddress(at indexPath: IndexPath) -> Bool { true }
    func renameAddress(at indexPath: IndexPath, newName: String?) {}
    func didTapSearchButton(text: String?) {}
    func didSelectAddress(at indexPath: IndexPath) {}
    func openAddress(_ address: String) {}
    func didTapPaste(text: String?) { pasted.append(text) }
}

@MainActor
private func subviews(of view: UIView) -> [UIView] {
    view.subviews + view.subviews.flatMap { subviews(of: $0) }
}

@MainActor
final class EmptyMainScreenUnitTests: XCTestCase {
    private func makeEmptyScreen(pasteboard: String?) -> (MainViewController, EmptyMainViewModelSpy, EmptyView) {
        let viewModel = EmptyMainViewModelSpy()
        let viewController = MainViewController(viewModel: viewModel)
        viewController.pasteboardText = { pasteboard }
        viewController.loadViewIfNeeded()
        viewModel.observableViewState.value = .emptyList
        let empty = subviews(of: viewController.view).compactMap { $0 as? EmptyView }.first!
        return (viewController, viewModel, empty)
    }

    private func button(_ title: String, in view: UIView) -> UIButton? {
        subviews(of: view).compactMap { $0 as? UIButton }.first { $0.configuration?.title == title }
    }

    func testItExplainsTrackingInATitleAndASentence() {
        let (_, _, empty) = makeEmptyScreen(pasteboard: nil)
        let texts = subviews(of: empty).compactMap { ($0 as? UILabel)?.text }

        XCTAssertTrue(texts.contains("No tracked addresses yet"))
        XCTAssertTrue(texts.contains("Search for an address, then tap Track address to follow its balance here."))
        XCTAssertFalse(texts.contains { $0.contains(":(") })
        XCTAssertTrue(subviews(of: empty).contains { ($0 as? UIImageView)?.image == UIImage(named: "sadDog") }, "the sad doge stays")
    }

    func testItOffersToScanAndToPaste() throws {
        let (_, _, empty) = makeEmptyScreen(pasteboard: nil)

        let scan = try XCTUnwrap(button("Scan QR", in: empty))
        let paste = try XCTUnwrap(button("Paste", in: empty))

        XCTAssertEqual(scan.accessibilityLabel, "Scan QR code")
        XCTAssertEqual(paste.accessibilityLabel, "Paste an address")
        XCTAssertEqual(scan.configuration?.baseBackgroundColor, R.Colors.accent, "the primary button")
        XCTAssertNotEqual(paste.configuration?.baseBackgroundColor, R.Colors.accent)
    }

    func testScanDoesWhatTheScanButtonOfTheSearchDoes() throws {
        let (viewController, _, empty) = makeEmptyScreen(pasteboard: nil)
        let searchScan = try XCTUnwrap(subviews(of: viewController.view).compactMap { $0 as? UIButton }
            .first { $0.accessibilityLabel == "Scan QR code" && $0.configuration?.title == nil })

        let actions = try XCTUnwrap(button("Scan QR", in: empty)).actions(forTarget: viewController, forControlEvent: .touchUpInside)

        XCTAssertEqual(actions?.count, 1)
        XCTAssertEqual(actions, searchScan.actions(forTarget: viewController, forControlEvent: .touchUpInside))
    }

    func testPasteGivesThePasteboardToTheSearch() throws {
        let (viewController, viewModel, empty) = makeEmptyScreen(pasteboard: " \(DogeChainFixtures.address)\n")

        try XCTUnwrap(button("Paste", in: empty)).sendActions(for: .touchUpInside)

        XCTAssertEqual(viewModel.pasted, [" \(DogeChainFixtures.address)\n"])
        let searchBar = try XCTUnwrap(subviews(of: viewController.view).compactMap { $0 as? UISearchBar }.first)
        XCTAssertEqual(searchBar.text, DogeChainFixtures.address)
    }

    func testOtherScreensKeepAPlainMessage() {
        let empty = EmptyView()
        empty.text = "Block not found"

        XCTAssertTrue(subviews(of: empty).compactMap { $0 as? UIButton }.isEmpty)
        XCTAssertEqual(subviews(of: empty).compactMap { $0 as? UILabel }.filter { !$0.isHidden }.map(\.text), ["Block not found"])
    }
}
