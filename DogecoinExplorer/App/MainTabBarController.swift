//
//  MainTabBarController.swift
//  DogecoinExplorer
//
//  The root of the app: one tab per section, each in its own navigation controller.
//

import UIKit

final class MainTabBarController: UITabBarController {
    /// One tab: its title, its SF Symbol and its first screen.
    struct Tab {
        let title: String
        let systemImage: String
        let rootViewController: UIViewController
    }

    init(tabs: [Tab]) {
        super.init(nibName: nil, bundle: nil)
        viewControllers = tabs.map(Self.makeNavigationController)
        configureAppearance()
    }

    required init?(coder: NSCoder) {
        fatalError("storyboards are incompatible with truth and beauty")
    }

    /// Shows what a widget link points to: its tab at the first screen, and the address on top of it.
    func open(_ link: DeepLink) {
        presentedViewController?.dismiss(animated: false)
        switch link {
        case .price:
            select(NetworkViewController.self)
        case .portfolio:
            select(MainViewController.self)
        case .address(let address):
            select(MainViewController.self)?.openAddress(address)
        }
    }
}

// MARK: - Private Methods
private extension MainTabBarController {
    /// Selects the tab whose first screen is a `T`, back at that screen.
    @discardableResult
    func select<T: UIViewController>(_: T.Type) -> T? {
        for (index, controller) in (viewControllers ?? []).enumerated() {
            guard let navigation = controller as? UINavigationController,
                  let root = navigation.viewControllers.first as? T else { continue }
            selectedIndex = index
            navigation.popToRootViewController(animated: false)
            return root
        }
        return nil
    }

    /// Tab titles do not grow with Dynamic Type: the tab bar shows the large content viewer on a long press instead.
    static let tabTitleFont = UIFont(name: "DogeSans-Regular", size: 12) ?? .systemFont(ofSize: 12)

    static func makeNavigationController(for tab: Tab) -> UINavigationController {
        let navigationController = UINavigationController(rootViewController: tab.rootViewController)
        navigationController.navigationBar.titleTextAttributes = [.font: UIFont.dogeSans(style: .body)]
        navigationController.tabBarItem = UITabBarItem(
            title: tab.title,
            image: UIImage(systemName: tab.systemImage),
            selectedImage: UIImage(systemName: "\(tab.systemImage).fill") ?? UIImage(systemName: tab.systemImage)
        )
        return navigationController
    }

    func configureAppearance() {
        tabBar.overrideUserInterfaceStyle = .dark
        tabBar.tintColor = R.Colors.accent
        tabBar.unselectedItemTintColor = R.Colors.lightGray

        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = R.Colors.background
        appearance.shadowColor = R.Colors.elementBackground
        for layout in [appearance.stackedLayoutAppearance, appearance.inlineLayoutAppearance, appearance.compactInlineLayoutAppearance] {
            layout.normal.iconColor = R.Colors.lightGray
            layout.normal.titleTextAttributes = [.font: Self.tabTitleFont, .foregroundColor: R.Colors.lightGray]
            layout.selected.iconColor = R.Colors.accent
            layout.selected.titleTextAttributes = [.font: Self.tabTitleFont, .foregroundColor: R.Colors.accent]
        }
        tabBar.standardAppearance = appearance
        tabBar.scrollEdgeAppearance = appearance
    }
}
