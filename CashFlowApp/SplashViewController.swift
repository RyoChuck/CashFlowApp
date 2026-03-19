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
        graphVC.tabBarItem = UITabBarItem(title: "グラフ", image: UIImage(systemName: "chart.bar"), tag: 2)

        let forecastVC = ForecastViewController()
        forecastVC.tabBarItem = UITabBarItem(title: "予測", image: UIImage(systemName: "chart.line.uptrend.xyaxis"), tag: 3)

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
    }
}
