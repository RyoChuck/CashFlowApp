import UIKit
import Lottie

class SplashViewController: UIViewController {

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white

        // JSONファイルの確認
        if let path = Bundle.main.path(forResource: "Abstract blue and yellow", ofType: "json") {
            print("✅ JSONファイル見つかりました: \(path)")
        } else {
            print("❌ JSONファイルが見つかりません")
        }

        let animationView = LottieAnimationView(name: "Abstract blue and yellow")
        animationView.frame = view.bounds
        animationView.contentMode = .scaleAspectFill
        animationView.loopMode = .playOnce
        animationView.animationSpeed = 1.0
        view.addSubview(animationView)

        animationView.play { [weak self] finished in
            if finished {
                self?.goToMainApp()
            }
        }
    }

    func goToMainApp() {
        let tabBarController = UITabBarController()

        let inputVC = InputViewController()
        inputVC.tabBarItem = UITabBarItem(title: "支出", image: UIImage(systemName: "minus.circle"), tag: 0)

        let incomeVC = IncomeViewController()
        incomeVC.tabBarItem = UITabBarItem(title: "収入", image: UIImage(systemName: "plus.circle"), tag: 1)

        let graphVC = GraphViewController()
        graphVC.tabBarItem = UITabBarItem(title: "支出収入変化", image: UIImage(systemName: "chart.bar"), tag: 2)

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

        guard let window = view.window else { return }
        UIView.transition(with: window, duration: 0.5, options: .transitionCrossDissolve) {
            window.rootViewController = tabBarController
        }

        // ✅ 初回起動時のみプライバシーポップアップを表示
        let hasShownPrivacyNotice = UserDefaults.standard.bool(forKey: "hasShownPrivacyNotice")
        if !hasShownPrivacyNotice {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                let alert = UIAlertController(
                    title: "🔒 データについて",
                    message: "このアプリに入力された収入・支出などのデータは、すべてこのiPhone内にのみ保存されます。\n\nインターネットへの送信や外部サーバーへの保存は一切行いません。安心してご利用ください。",
                    preferredStyle: .alert
                )
                alert.addAction(UIAlertAction(title: "OK", style: .default))
                tabBarController.present(alert, animated: true)
                UserDefaults.standard.set(true, forKey: "hasShownPrivacyNotice")
            }
        }
    }
}
