import UIKit

class AnalysisViewController: UIViewController {

    let tableView: UITableView = {
        let tv = UITableView(frame: .zero, style: .insetGrouped)
        tv.translatesAutoresizingMaskIntoConstraints = false
        return tv
    }()

    struct MenuItem {
        let title: String
        let subtitle: String
        let icon: String
        let color: UIColor
        let isPremium: Bool
    }

    let menuItems: [MenuItem] = [
        MenuItem(title: "万が一(死亡）時診断",
                 subtitle: "遺族への資産・収支をシミュレーション",
                 icon: "heart.text.clipboard",
                 color: .systemRed,
                 isPremium: false),
        MenuItem(title: "投資シミュレーション",
                 subtitle: "資産運用の効果を試算",
                 icon: "chart.line.uptrend.xyaxis.circle",
                 color: .systemGreen,
                 isPremium: false),
        MenuItem(title: "保険診断",
                 subtitle: "必要な保険額を診断",
                 icon: "shield.lefthalf.filled",
                 color: .systemBlue,
                 isPremium: true),
        MenuItem(title: "節税シミュレーション",
                 subtitle: "iDeCo・NISAの効果を試算",
                 icon: "yensign.circle",
                 color: .systemOrange,
                 isPremium: true),
    ]

    override func viewDidLoad() {
        super.viewDidLoad()
        setOrangeTitleView("分析")
        view.backgroundColor = .systemGroupedBackground

        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(AnalysisMenuCell.self, forCellReuseIdentifier: "AnalysisMenuCell")
    }
}

// MARK: - TableView
extension AnalysisViewController: UITableViewDelegate, UITableViewDataSource {

    func numberOfSections(in tableView: UITableView) -> Int { return 1 }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return menuItems.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        return "診断・シミュレーション"
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "AnalysisMenuCell", for: indexPath) as! AnalysisMenuCell
        cell.configure(item: menuItems[indexPath.row])
        return cell
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 72
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let item = menuItems[indexPath.row]

        if item.isPremium && indexPath.row != 1 {
            let alert = UIAlertController(
                title: "🔒 プレミアム機能",
                message: "この機能は近日公開予定です！",
                preferredStyle: .alert
            )
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
            return
        }

        // 死亡診断
        if indexPath.row == 0 {
            let vc = DeathDiagnosisViewController()
            navigationController?.pushViewController(vc, animated: true)
        }

        // 投資シミュレーション
        if indexPath.row == 1 {
            let vc = InvestmentSimulationViewController()
            navigationController?.pushViewController(vc, animated: true)
        }
    }
}

// MARK: - AnalysisMenuCell
class AnalysisMenuCell: UITableViewCell {

    let iconView: UIImageView = {
        let iv = UIImageView()
        iv.contentMode = .scaleAspectFit
        iv.translatesAutoresizingMaskIntoConstraints = false
        return iv
    }()

    let titleLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.boldSystemFont(ofSize: 16)
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    let subtitleLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 12)
        label.textColor = .secondaryLabel
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    let lockIcon: UILabel = {
        let label = UILabel()
        label.text = "🔒"
        label.font = UIFont.systemFont(ofSize: 16)
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        accessoryType = .disclosureIndicator

        contentView.addSubview(iconView)
        contentView.addSubview(titleLabel)
        contentView.addSubview(subtitleLabel)
        contentView.addSubview(lockIcon)

        NSLayoutConstraint.activate([
            iconView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            iconView.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 36),
            iconView.heightAnchor.constraint(equalToConstant: 36),

            titleLabel.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 12),
            titleLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 16),
            titleLabel.trailingAnchor.constraint(equalTo: lockIcon.leadingAnchor, constant: -8),

            subtitleLabel.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 12),
            subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 4),
            subtitleLabel.trailingAnchor.constraint(equalTo: lockIcon.leadingAnchor, constant: -8),

            lockIcon.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -32),
            lockIcon.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    func configure(item: AnalysisViewController.MenuItem) {
        titleLabel.text = item.title
        subtitleLabel.text = item.subtitle
        lockIcon.isHidden = !item.isPremium
        let config = UIImage.SymbolConfiguration(pointSize: 24, weight: .medium)
        iconView.image = UIImage(systemName: item.icon, withConfiguration: config)
        iconView.tintColor = item.color
    }
}
