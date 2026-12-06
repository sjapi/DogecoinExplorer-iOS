//
//  AppShellUnitTests.swift
//  DogecoinExplorerUnitTests
//
//  The tab bar root and the placeholder modules other screens grow from.
//

import XCTest
@testable import DogecoinExplorer

@MainActor
final class AppShellUnitTests: XCTestCase {
    private func makeRoot() throws -> UITabBarController {
        try XCTUnwrap(Assembly.setupRootModule() as? UITabBarController)
    }

    private func rootViewControllers(of tabBarController: UITabBarController) throws -> [UIViewController] {
        try (tabBarController.viewControllers ?? []).map {
            try XCTUnwrap(($0 as? UINavigationController)?.viewControllers.first, "every tab is a navigation controller")
        }
    }

    // MARK: - Tabs
    func testRootHasAddressesAndNetworkTabs() throws {
        let root = try makeRoot()

        XCTAssertEqual(root.viewControllers?.map { $0.tabBarItem.title }, ["Addresses", "Network"])
        let roots = try rootViewControllers(of: root)
        XCTAssertTrue(roots.first is MainViewController)
        XCTAssertTrue(roots.last is NetworkViewController)
        XCTAssertEqual(root.selectedIndex, 0)
    }

    func testScreenTitlesDoNotRenameTheTabs() throws {
        let root = try makeRoot()
        try rootViewControllers(of: root).forEach { $0.loadViewIfNeeded() }

        XCTAssertEqual(root.viewControllers?.map { $0.tabBarItem.title }, ["Addresses", "Network"])
    }

    func testEveryTabHasAnIconAndAnAccessibleName() throws {
        for item in try makeRoot().viewControllers?.compactMap({ $0.tabBarItem }) ?? [] {
            XCTAssertNotNil(item.image)
            XCTAssertNotNil(item.selectedImage)
            XCTAssertFalse((item.title ?? "").isEmpty)
        }
    }

    func testTabBarIsDarkWithAccentTint() throws {
        let tabBar = try makeRoot().tabBar

        XCTAssertEqual(tabBar.tintColor, R.Colors.accent)
        XCTAssertEqual(tabBar.unselectedItemTintColor, R.Colors.lightGray)
        XCTAssertEqual(tabBar.overrideUserInterfaceStyle, .dark)
        let appearance = tabBar.standardAppearance
        XCTAssertEqual(appearance.backgroundColor, R.Colors.background)
        XCTAssertEqual(tabBar.scrollEdgeAppearance, appearance)
        let normal = appearance.stackedLayoutAppearance.normal
        let selected = appearance.stackedLayoutAppearance.selected
        XCTAssertTrue((normal.titleTextAttributes[.font] as? UIFont)?.fontName.hasPrefix("DogeSans") ?? false)
        XCTAssertEqual(normal.titleTextAttributes[.foregroundColor] as? UIColor, R.Colors.lightGray)
        XCTAssertEqual(selected.titleTextAttributes[.foregroundColor] as? UIColor, R.Colors.accent)
        XCTAssertEqual(selected.iconColor, R.Colors.accent)
    }

    func testNavigationTitlesUseDogeSans() throws {
        for case let navigation as UINavigationController in try makeRoot().viewControllers ?? [] {
            let font = navigation.navigationBar.titleTextAttributes?[.font] as? UIFont
            XCTAssertTrue(font?.fontName.hasPrefix("DogeSans") ?? false)
        }
    }

    // MARK: - Network placeholder
    func testNetworkModule() throws {
        let navigation = try XCTUnwrap(Assembly.setupNetworkModule() as? NetworkViewController)
        navigation.loadViewIfNeeded()

        XCTAssertEqual(navigation.navigationItem.title, "Network")
        XCTAssertEqual(navigation.view.backgroundColor, R.Colors.background)
        XCTAssertEqual(navigation.navigationItem.backButtonDisplayMode, .minimal)
    }

    func testNetworkViewModelTitle() {
        let viewModel = NetworkViewModelImpl(networkManager: FakeNetworkManager())
        viewModel.viewDidLoad()
        XCTAssertEqual(viewModel.title, "Network")
    }

    // MARK: - Block placeholder
    func testBlockModuleKeepsTheIdItWasOpenedWith() throws {
        for id in ["6000000", "1a91e3dace36e2be3bf030a65679fe821aa1d6ef92e7c9902eb318182c355691"] {
            let viewController = try XCTUnwrap(Assembly.setupBlockModule(id: id) as? BlockViewController)
            viewController.loadViewIfNeeded()

            XCTAssertEqual(viewController.viewModel.blockID, id)
            XCTAssertEqual(viewController.view.backgroundColor, R.Colors.background)
            XCTAssertEqual(viewController.navigationItem.backButtonDisplayMode, .minimal)
        }
    }

    func testBlockViewModelTitle() {
        XCTAssertEqual(BlockViewModelImpl(blockID: "6000000", networkManager: FakeNetworkManager()).title, "Block 6000000")
        let hash = "1a91e3dace36e2be3bf030a65679fe821aa1d6ef92e7c9902eb318182c355691"
        XCTAssertEqual(BlockViewModelImpl(blockID: hash, networkManager: FakeNetworkManager()).title, "Block 1a91e3da…2c355691")
    }
}
