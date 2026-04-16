//
//  SceneDelegate.swift
//  CashFlowApp
//
//  Created by Ryo Kakino on 2026/03/08.
//

import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?


    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = (scene as? UIWindowScene) else { return }
        
        let isFirstLaunch = !UserDefaults.standard.bool(forKey: "hasLaunchedBefore")
        if isFirstLaunch {
            let keys = UserDefaults.standard.dictionaryRepresentation().keys
            keys.forEach { UserDefaults.standard.removeObject(forKey: $0) }
            UserDefaults.standard.set(true, forKey: "hasLaunchedBefore")
        }
        
        let window = UIWindow(windowScene: windowScene)
        let tabBarController = UITabBarController()
        let tbAppearance = UITabBarAppearance()
        tbAppearance.configureWithOpaqueBackground()
        tbAppearance.backgroundColor = .systemBackground
        tabBarController.tabBar.standardAppearance   = tbAppearance
        tabBarController.tabBar.scrollEdgeAppearance = tbAppearance
        tabBarController.tabBar.isTranslucent        = false
        
        
        // タブ1：支出入力
        let inputVC = InputViewController()
        inputVC.tabBarItem = UITabBarItem(title: "支出", image: UIImage(systemName: "minus.circle"), tag: 0)
        
        // タブ2：収入入力
        // タブ2：収入入力
        let incomeVC = IncomeViewController()
        incomeVC.tabBarItem = UITabBarItem(title: "収入", image: UIImage(systemName: "plus.circle"), tag: 1)
        
        // タブ3：グラフ
        // タブ3：グラフ
        let graphVC = GraphViewController()  // ForecastViewController → GraphViewController
        graphVC.tabBarItem = UITabBarItem(title: "支出収入変化", image: UIImage(systemName: "chart.bar"), tag: 2)
        
        // タブ4：予測
        let forecastVC = ForecastViewController()
        forecastVC.tabBarItem = UITabBarItem(title: "資産推移予測", image: UIImage(systemName: "chart.line.uptrend.xyaxis"), tag: 3)
        
        let analysisVC = AnalysisViewController()
        analysisVC.tabBarItem = UITabBarItem(title: "分析", image: UIImage(systemName: "chart.pie"), tag: 4)

        tabBarController.viewControllers = [
            UINavigationController(rootViewController: inputVC),
            UINavigationController(rootViewController: incomeVC),
            UINavigationController(rootViewController: graphVC),
            UINavigationController(rootViewController: forecastVC),
            UINavigationController(rootViewController: analysisVC)
        ]
        
        window.rootViewController = SplashViewController()
        self.window = window
        window.makeKeyAndVisible()
    }
    
    
    func sceneDidDisconnect(_ scene: UIScene) {
        // Called as the scene is being released by the system.
        // This occurs shortly after the scene enters the background, or when its session is discarded.
        // Release any resources associated with this scene that can be re-created the next time the scene connects.
        // The scene may re-connect later, as its session was not necessarily discarded (see `application:didDiscardSceneSessions` instead).
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
        // Called when the scene has moved from an inactive state to an active state.
        // Use this method to restart any tasks that were paused (or not yet started) when the scene was inactive.
    }

    func sceneWillResignActive(_ scene: UIScene) {
        // Called when the scene will move from an active state to an inactive state.
        // This may occur due to temporary interruptions (ex. an incoming phone call).
    }

    func sceneWillEnterForeground(_ scene: UIScene) {
        // Called as the scene transitions from the background to the foreground.
        // Use this method to undo the changes made on entering the background.
    }

    func sceneDidEnterBackground(_ scene: UIScene) {
        // Called as the scene transitions from the foreground to the background.
        // Use this method to save data, release shared resources, and store enough scene-specific state information
        // to restore the scene back to its current state.
    }


}

