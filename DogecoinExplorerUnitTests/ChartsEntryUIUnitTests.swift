//
//  ChartsEntryUIUnitTests.swift
//  DogecoinExplorerUnitTests
//

import XCTest
@testable import DogecoinExplorer

@MainActor
final class ChartsEntryUIUnitTests: XCTestCase {
    private func makeNetworkScreen() -> (NetworkViewController, UINavigationController) {
        let network = NetworkViewController(viewModel: NetworkViewModelImpl(networkManager: FakeNetworkManager()))
        let navigation = UINavigationController(rootViewController: network)
        network.loadViewIfNeeded()
        return (network, navigation)
    }

    private func rows(in view: UIView) -> [DisclosureRowControl] {
        view.subviews.flatMap { ($0 as? DisclosureRowControl).map { [$0] } ?? rows(in: $0) }
    }

    func testNetworkScreenOpensTheCharts() {
        let (network, navigation) = makeNetworkScreen()

        network.viewModel.didTapCharts()

        XCTAssertTrue(navigation.viewControllers.last is ChartsViewController)
    }

    func testChartsRowOpensTheCharts() throws {
        let (network, navigation) = makeNetworkScreen()
        let row = try XCTUnwrap(rows(in: network.view).first { $0.accessibilityLabel == "Charts" })

        row.sendActions(for: .touchUpInside)

        XCTAssertTrue(navigation.viewControllers.last is ChartsViewController)
    }
}
