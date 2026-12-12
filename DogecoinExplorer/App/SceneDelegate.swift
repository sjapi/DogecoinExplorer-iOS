//
//  SceneDelegate.swift
//  DogeExplorerApp_iOS
//
//  Created by Arseniy Zolotarev on 13.04.2023.
//

import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        
        window = UIWindow(windowScene: windowScene)
        let root = Assembly.setupRootModule()
        #if DEBUG
        // screenshots of any tab without tapping: `xcrun simctl launch <device> <bundle id> -selectedTab 1`
        if let tabBarController = root as? UITabBarController {
            tabBarController.selectedIndex = UserDefaults.standard.integer(forKey: "selectedTab")
        }
        #endif
        window?.rootViewController = root
        window?.overrideUserInterfaceStyle = .dark
        window?.makeKeyAndVisible()
        connectionOptions.urlContexts.first.map { open($0.url) }
    }

    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        URLContexts.first.map { open($0.url) }
    }

    /// A widget tap: `dogeexplorer://…` (`DeepLink`).
    private func open(_ url: URL) {
        guard let link = DeepLink(url: url) else { return }
        (window?.rootViewController as? MainTabBarController)?.open(link)
    }
}

