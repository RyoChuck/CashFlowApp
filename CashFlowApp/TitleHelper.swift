import UIKit

extension UIViewController {
    func setOrangeTitleView(_ title: String) {
        let label = UILabel()
        label.text = title
        label.textColor = .white
        label.font = UIFont.boldSystemFont(ofSize: 24)
        label.textAlignment = .center
        label.backgroundColor = .systemOrange
        label.layer.cornerRadius = 0
        label.layer.masksToBounds = true

        // 画面幅に合わせて動的に設定
        let screenWidth = UIScreen.main.bounds.width
        label.frame = CGRect(x: 0, y: 0, width: screenWidth, height: 40)

        navigationItem.titleView = label
    }
}
