//
//  DeepLinkRoutingUnitTests.swift
//  DogecoinExplorerUnitTests
//
//  What the app shows when a widget opens it with a link.
//

import XCTest
@testable import DogecoinExplorer

private final class MainViewModelSpy: MainViewModel {
    var observableViewState: Observable<MainViewState> = .init(value: .initial)
    var trackedAddresses: [(address: String, name: String)] = []
    private(set) var openedAddresses: [String] = []
    func viewWillAppear() {}
    func deleteAddress(at indexPath: IndexPath) -> Bool { true }
    func renameAddress(at indexPath: IndexPath, newName: String?) {}
    func didTapSearchButton(text: String?) {}
    func didSelectAddress(at indexPath: IndexPath) {}
    func openAddress(_ address: String) { openedAddresses.append(address) }
}

@MainActor
final class DeepLinkRoutingUnitTests: XCTestCase {
    private let viewModel = MainViewModelSpy()

    private func makeRoot() -> MainTabBarController {
        MainTabBarController(tabs: [
            .init(title: "Addresses", systemImage: "list.bullet.rectangle",
                  rootViewController: MainViewController(viewModel: viewModel)),
            .init(title: "Network", systemImage: "cube", rootViewController: Assembly.setupNetworkModule()),
        ])
    }

    func testPriceOpensTheNetworkTab() {
        let root = makeRoot()

        root.open(.price)

        XCTAssertEqual(root.selectedIndex, 1)
    }

    func testPortfolioOpensTheAddressesTabAtItsFirstScreen() throws {
        let root = makeRoot()
        let navigation = try XCTUnwrap(root.viewControllers?.first as? UINavigationController)
        navigation.pushViewController(UIViewController(), animated: false)
        root.selectedIndex = 1

        root.open(.portfolio)

        XCTAssertEqual(root.selectedIndex, 0)
        XCTAssertEqual(navigation.viewControllers.count, 1)
        XCTAssertTrue(viewModel.openedAddresses.isEmpty)
    }

    func testAddressOpensTheAddressFromTheAddressesTab() {
        let root = makeRoot()
        root.selectedIndex = 1

        root.open(.address(TestData.address))

        XCTAssertEqual(root.selectedIndex, 0)
        XCTAssertEqual(viewModel.openedAddresses, [TestData.address])
    }

    func testMainViewModelOpensTheAddressLikeASearch() async throws {
        let network = FakeNetworkManager()
        let sut = MainViewModelImpl(networkManager: network, storageManager: FakeStorageManager())
        let pushed = expectation(description: "pushed")
        sut.observableViewState.bind { state in
            if case .push(let model) = state, model.address == TestData.address { pushed.fulfill() }
        }

        sut.openAddress(TestData.address)

        await fulfillment(of: [pushed], timeout: 2)
    }

    /// iOS only hands the app links of a scheme it declares.
    func testAppDeclaresTheWidgetURLScheme() {
        let types = Bundle(for: CoreDataStorageManager.self).infoDictionary?["CFBundleURLTypes"] as? [[String: Any]] ?? []
        let schemes = types.flatMap { $0["CFBundleURLSchemes"] as? [String] ?? [] }
        XCTAssertTrue(schemes.contains(DeepLink.scheme))
    }
}
