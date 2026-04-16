
import UIKit

// MARK: - カテゴリモデル
struct ExpenseCategory {
    let name: String
    var divider: Int
    let group: String
    let isCustomDivider: Bool

    init(name: String, divider: Int, group: String, isCustomDivider: Bool = false) {
        self.name = name
        self.divider = divider
        self.group = group
        self.isCustomDivider = isCustomDivider
    }

    var monthlyAmount: Double {
        let amount = InputViewController.loadExpense(category: name)
        let d = isCustomDivider ? InputViewController.loadDivider(category: name) : divider
        guard d > 0 else { return 0 }
        return amount / Double(d)
    }
}

// MARK: - イベントモデル
struct EventItem: Codable {
    let id: String
    let name: String
    let amount: Double
    let years: Int
    let startAge: Int

    init(id: String, name: String, amount: Double, years: Int, startAge: Int = 0) {
        self.id = id
        self.name = name
        self.amount = amount
        self.years = years
        self.startAge = startAge
    }
}

// MARK: - 年齢別支出モデル
struct AgeExpense: Codable {
    let id: String
    let age: Int
    let monthlyAmount: Double
}

// MARK: - 子供モデル
struct Child: Codable {
    let id: String
    var name: String
    var currentAge: Int

    static let defaultCosts: [(stage: String, ageRange: ClosedRange<Int>, publicCost: Double, privateCost: Double)] = [
        ("幼稚園・保育園", 3...5,   23 * 10000, 53 * 10000),
        ("小学校",         6...11,  35 * 10000, 167 * 10000),
        ("中学校",         12...14, 53 * 10000, 143 * 10000),
        ("高校",           15...17, 51 * 10000, 105 * 10000),
        ("大学・専門学校", 18...21, 82 * 10000, 152 * 10000),
    ]
}

// MARK: - 教育費設定モデル
struct EducationSetting: Codable {
    let childId: String
    let stage: String
    var isPrivate: Bool
    var customAmount: Double?

    var yearlyAmount: Double {
        if let custom = customAmount { return custom }
        guard let def = Child.defaultCosts.first(where: { $0.stage == stage }) else { return 0 }
        return isPrivate ? def.privateCost : def.publicCost
    }
}

class InputViewController: UIViewController {

    // MARK: - カテゴリ定義
    let categoryGroups: [(title: String, items: [ExpenseCategory])] = [
        ("生活費", [
            ExpenseCategory(name: "食費", divider: 1, group: "生活費"),
            ExpenseCategory(name: "光熱費", divider: 1, group: "生活費"),
            ExpenseCategory(name: "通信費", divider: 1, group: "生活費"),
            ExpenseCategory(name: "雑費", divider: 1, group: "生活費"),
            ExpenseCategory(name: "小遣い", divider: 1, group: "生活費"),
            ExpenseCategory(name: "使途不明金", divider: 1, group: "生活費"),
        ]),
        ("自動車関連", [
            ExpenseCategory(name: "ガソリン代", divider: 1, group: "自動車関連"),
            ExpenseCategory(name: "車検", divider: 24, group: "自動車関連"),
            ExpenseCategory(name: "保険（自動車）", divider: 12, group: "自動車関連"),
            ExpenseCategory(name: "自動車税", divider: 12, group: "自動車関連"),
        ]),
        ("住宅関連", [
            ExpenseCategory(name: "家賃・ローン", divider: 1, group: "住宅関連"),
            ExpenseCategory(name: "管理費・修繕積立金", divider: 1, group: "住宅関連"),
            ExpenseCategory(name: "固定資産税", divider: 12, group: "住宅関連"),
            ExpenseCategory(name: "リフォーム代", divider: 12, group: "住宅関連", isCustomDivider: true),
        ])
    ]

    // MARK: - データ保存（支出）
    static func saveExpense(category: String, amount: Double) {
        UserDefaults.standard.set(amount, forKey: "expense_\(category)")
    }

    static func loadExpense(category: String) -> Double {
        return UserDefaults.standard.double(forKey: "expense_\(category)")
    }

    static func saveDivider(category: String, months: Int) {
        UserDefaults.standard.set(months, forKey: "divider_\(category)")
    }

    static func loadDivider(category: String) -> Int {
        let val = UserDefaults.standard.integer(forKey: "divider_\(category)")
        return val > 0 ? val : 12
    }

    static func totalMonthlyExpense() -> Double {
        let all: [ExpenseCategory] = [
            ExpenseCategory(name: "食費", divider: 1, group: "生活費"),
            ExpenseCategory(name: "光熱費", divider: 1, group: "生活費"),
            ExpenseCategory(name: "通信費", divider: 1, group: "生活費"),
            ExpenseCategory(name: "雑費", divider: 1, group: "生活費"),
            ExpenseCategory(name: "小遣い", divider: 1, group: "生活費"),
            ExpenseCategory(name: "使途不明金", divider: 1, group: "生活費"),
            ExpenseCategory(name: "ガソリン代", divider: 1, group: "自動車関連"),
            ExpenseCategory(name: "車検", divider: 24, group: "自動車関連"),
            ExpenseCategory(name: "保険（自動車）", divider: 12, group: "自動車関連"),
            ExpenseCategory(name: "自動車税", divider: 12, group: "自動車関連"),
            ExpenseCategory(name: "家賃・ローン", divider: 1, group: "住宅関連"),
            ExpenseCategory(name: "管理費・修繕積立金", divider: 1, group: "住宅関連"),
            ExpenseCategory(name: "固定資産税", divider: 12, group: "住宅関連"),
            ExpenseCategory(name: "リフォーム代", divider: 12, group: "住宅関連", isCustomDivider: true),
        ]
        return all.reduce(0) { $0 + $1.monthlyAmount }
    }

    // MARK: - 年齢別支出
    static func saveAgeExpenses(_ items: [AgeExpense]) {
        if let data = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(data, forKey: "age_expenses")
        }
    }

    static func loadAgeExpenses() -> [AgeExpense] {
        guard let data = UserDefaults.standard.data(forKey: "age_expenses"),
              let items = try? JSONDecoder().decode([AgeExpense].self, from: data) else { return [] }
        return items.sorted { $0.age < $1.age }
    }

    // 指定年齢での月平均支出（年齢別設定があれば置き換え）
    static func totalMonthlyExpenseAt(age: Int) -> Double {
        let ageExpenses = loadAgeExpenses()
        if ageExpenses.isEmpty { return totalMonthlyExpense() }
        let applicable = ageExpenses.filter { $0.age <= age }.sorted { $0.age > $1.age }
        return applicable.first?.monthlyAmount ?? totalMonthlyExpense()
    }

    // MARK: - イベントデータ
    static func saveEvents(_ events: [EventItem]) {
        if let data = try? JSONEncoder().encode(events) {
            UserDefaults.standard.set(data, forKey: "events")
        }
    }

    static func loadEvents() -> [EventItem] {
        guard let data = UserDefaults.standard.data(forKey: "events"),
              let events = try? JSONDecoder().decode([EventItem].self, from: data) else { return [] }
        return events
    }

    // MARK: - 子供データ
    static func saveChildren(_ items: [Child]) {
        if let data = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(data, forKey: "kids")
        }
    }

    static func loadChildren() -> [Child] {
        guard let data = UserDefaults.standard.data(forKey: "kids"),
              let items = try? JSONDecoder().decode([Child].self, from: data) else { return [] }
        return items
    }

    static func saveEducationSettings(_ settings: [EducationSetting]) {
        if let data = try? JSONEncoder().encode(settings) {
            UserDefaults.standard.set(data, forKey: "education_settings")
        }
    }

    static func loadEducationSettings() -> [EducationSetting] {
        guard let data = UserDefaults.standard.data(forKey: "education_settings"),
              let settings = try? JSONDecoder().decode([EducationSetting].self, from: data) else { return [] }
        return settings
    }

    static func yearlyEducationExpense(atParentAge parentAge: Int) -> Double {
        let kids = loadChildren()
        let settings = loadEducationSettings()
        let currentParentAge = IncomeViewController.loadCurrentAge()
        var total: Double = 0
        for kid in kids {
            let yearsFromNow = parentAge - currentParentAge
            let childAge = kid.currentAge + yearsFromNow
            guard childAge >= 0 else { continue }
            for stageDef in Child.defaultCosts {
                if stageDef.ageRange.contains(childAge) {
                    let setting = settings.first(where: { $0.childId == kid.id && $0.stage == stageDef.stage })
                    let isPrivate = setting?.isPrivate ?? false
                    let amount = isPrivate ? stageDef.privateCost : stageDef.publicCost
                    total += amount
                }
            }
        }
        return total
    }

    // MARK: - UI
    let tableView: UITableView = {
        let tv = UITableView(frame: .zero, style: .insetGrouped)
        tv.translatesAutoresizingMaskIntoConstraints = false
        return tv
    }()

    let monthlyTotalLabel: UILabel = {
        let label = UILabel()
        label.textAlignment = .center
        label.font = UIFont.boldSystemFont(ofSize: 19)
        label.textColor = .systemRed
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    var events: [EventItem] = []
    var kids: [Child] = []
    var educationSettings: [EducationSetting] = []
    var ageExpenses: [AgeExpense] = []

    let ageExpenseSection = 3   // 年齢別支出
    let educationSection = 4    // 教育費
    var eventSection: Int { return categoryGroups.count + 2 }  // 5

    // MARK: - ライフサイクル
    override func viewDidLoad() {
        super.viewDidLoad()
        setOrangeTitleView("支出入力")
        applySpringBackground()

        view.addSubview(monthlyTotalLabel)
        view.addSubview(tableView)
        tableView.backgroundColor = .clear
        
    

        NSLayoutConstraint.activate([
            monthlyTotalLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            monthlyTotalLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            monthlyTotalLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            tableView.topAnchor.constraint(equalTo: monthlyTotalLabel.bottomAnchor, constant: 8),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(ExpenseCell.self, forCellReuseIdentifier: "ExpenseCell")
        tableView.register(EventCell.self, forCellReuseIdentifier: "EventCell")
        tableView.register(EducationChildCell.self, forCellReuseIdentifier: "EducationChildCell")
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "AddCell")

        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillShow(_:)), name: UIResponder.keyboardWillShowNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillHide(_:)), name: UIResponder.keyboardWillHideNotification, object: nil)

        events = InputViewController.loadEvents()
        kids = InputViewController.loadChildren()
        educationSettings = InputViewController.loadEducationSettings()
        ageExpenses = InputViewController.loadAgeExpenses()
        updateTotals()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if let tabBar = tabBarController?.tabBar {
            let a = UITabBarAppearance()
            a.configureWithOpaqueBackground()
            a.backgroundColor = .systemBackground
            tabBar.standardAppearance = a
            tabBar.scrollEdgeAppearance = a
        }
        events = InputViewController.loadEvents()
        kids = InputViewController.loadChildren()
        educationSettings = InputViewController.loadEducationSettings()
        ageExpenses = InputViewController.loadAgeExpenses()
        tableView.reloadData()
        updateTotals()
    }

    func updateTotals() {
        let monthly = InputViewController.totalMonthlyExpense()
        monthlyTotalLabel.text = "月平均支出合計：¥\(Int(monthly).formatted())"
    }

    // MARK: - 年齢別支出アラート
    func showAgeExpenseAlert(editing item: AgeExpense? = nil) {
        let fmt = NumberFormatter()
        fmt.numberStyle = .decimal
        let alert = UIAlertController(title: "年齢別支出", message: "年齢と月額支出を入力してください", preferredStyle: .alert)
        alert.addTextField { tf in
            tf.placeholder = "年齢（例：65）"
            tf.keyboardType = .numberPad
            tf.text = item != nil ? "\(item!.age)" : ""
        }
        alert.addTextField { tf in
            tf.placeholder = "月額支出（例：250,000）"
            tf.keyboardType = .decimalPad
            tf.text = item != nil ? (fmt.string(from: NSNumber(value: Int(item!.monthlyAmount))) ?? "\(Int(item!.monthlyAmount))") : ""
        }
        alert.addAction(UIAlertAction(title: "キャンセル", style: .cancel))
        alert.addAction(UIAlertAction(title: item != nil ? "更新" : "追加", style: .default) { [weak self] _ in
            guard let self = self,
                  let ageText = alert.textFields?[0].text, let age = Int(ageText),
                  let amountText = alert.textFields?[1].text,
                  let amount = Double(amountText.replacingOccurrences(of: ",", with: "")) else { return }
            var updated = InputViewController.loadAgeExpenses()
            let newItem = AgeExpense(id: item?.id ?? UUID().uuidString, age: age, monthlyAmount: amount)
            if let item = item, let idx = updated.firstIndex(where: { $0.id == item.id }) {
                updated[idx] = newItem
            } else {
                updated.append(newItem)
            }
            updated.sort { $0.age < $1.age }
            InputViewController.saveAgeExpenses(updated)
            self.ageExpenses = updated
            self.tableView.reloadSections(IndexSet(integer: self.ageExpenseSection), with: .automatic)
        })
        present(alert, animated: true)
    }

    // MARK: - イベント追加
    func showAddEventAlert(editing event: EventItem? = nil) {
        let fmt = NumberFormatter()
        fmt.numberStyle = .decimal
        let isEdit = event != nil
        let alert = UIAlertController(
            title: isEdit ? "イベントを編集" : "イベントを追加",
            message: "名前・金額・開始年齢・何年に1回かを入力",
            preferredStyle: .alert
        )
        alert.addTextField { tf in tf.placeholder = "名前（例：自動車購入）"; tf.text = event?.name ?? "" }
        alert.addTextField { tf in
            tf.placeholder = "金額（例：3,000,000）"; tf.keyboardType = .decimalPad
            tf.text = event != nil ? (fmt.string(from: NSNumber(value: Int(event!.amount))) ?? "\(Int(event!.amount))") : ""
        }
        alert.addTextField { tf in
            tf.placeholder = "開始年齢（例：35）"; tf.keyboardType = .numberPad
            tf.text = event != nil && event!.startAge > 0 ? "\(event!.startAge)" : ""
        }
        alert.addTextField { tf in
            tf.placeholder = "何年に1回（例：7）"; tf.keyboardType = .numberPad
            tf.text = event != nil ? "\(event!.years)" : ""
        }
        alert.addAction(UIAlertAction(title: "キャンセル", style: .cancel))
        alert.addAction(UIAlertAction(title: isEdit ? "更新" : "追加", style: .default) { [weak self] _ in
            guard let self = self,
                  let name = alert.textFields?[0].text, !name.isEmpty,
                  let amountText = alert.textFields?[1].text,
                  let amount = Double(amountText.replacingOccurrences(of: ",", with: "")),
                  let startAgeText = alert.textFields?[2].text,
                  let yearsText = alert.textFields?[3].text, let years = Int(yearsText), years > 0 else { return }
            let startAge = Int(startAgeText) ?? 0
            var updated = InputViewController.loadEvents()
            if let event = event, let idx = updated.firstIndex(where: { $0.id == event.id }) {
                updated[idx] = EventItem(id: event.id, name: name, amount: amount, years: years, startAge: startAge)
            } else {
                updated.append(EventItem(id: UUID().uuidString, name: name, amount: amount, years: years, startAge: startAge))
            }
            InputViewController.saveEvents(updated)
            self.events = updated
            self.tableView.reloadData()
        })
        present(alert, animated: true)
    }

    // MARK: - 子供追加
    func showAddChildAlert(editing kid: Child? = nil) {
        let alert = UIAlertController(
            title: kid != nil ? "子供を編集" : "子供を追加",
            message: "名前と現在の年齢を入力",
            preferredStyle: .alert
        )
        alert.addTextField { tf in tf.placeholder = "名前（例：太郎）"; tf.text = kid?.name ?? "" }
        alert.addTextField { tf in
            tf.placeholder = "現在の年齢（例：5）"; tf.keyboardType = .numberPad
            tf.text = kid != nil ? "\(kid!.currentAge)" : ""
        }
        alert.addAction(UIAlertAction(title: "キャンセル", style: .cancel))
        alert.addAction(UIAlertAction(title: kid != nil ? "更新" : "追加", style: .default) { [weak self] _ in
            guard let self = self,
                  let name = alert.textFields?[0].text, !name.isEmpty,
                  let ageText = alert.textFields?[1].text, let age = Int(ageText) else { return }
            var updated = InputViewController.loadChildren()
            let newKid = Child(id: kid?.id ?? UUID().uuidString, name: name, currentAge: age)
            if let kid = kid, let idx = updated.firstIndex(where: { $0.id == kid.id }) {
                updated[idx] = newKid
            } else {
                updated.append(newKid)
                var settings = InputViewController.loadEducationSettings()
                for stage in Child.defaultCosts {
                    settings.append(EducationSetting(childId: newKid.id, stage: stage.stage, isPrivate: false))
                }
                InputViewController.saveEducationSettings(settings)
                self.educationSettings = settings
            }
            InputViewController.saveChildren(updated)
            self.kids = updated
            self.tableView.reloadData()
        })
        present(alert, animated: true)
    }

    // MARK: - 教育費設定
    func showEducationSettingAlert(kid: Child, stage: (stage: String, ageRange: ClosedRange<Int>, publicCost: Double, privateCost: Double)) {
        let currentSetting = educationSettings.first(where: { $0.childId == kid.id && $0.stage == stage.stage })
        let isCurrentlyPrivate = currentSetting?.isPrivate ?? false
        let alert = UIAlertController(title: "\(kid.name) - \(stage.stage)", message: "公立・私立を選択", preferredStyle: .actionSheet)
        alert.addAction(UIAlertAction(title: "公立 ¥\(Int(stage.publicCost / 10000))万/年\(isCurrentlyPrivate ? "" : " ✓")", style: .default) { [weak self] _ in
            self?.updateEducationSetting(childId: kid.id, stage: stage.stage, isPrivate: false)
        })
        alert.addAction(UIAlertAction(title: "私立 ¥\(Int(stage.privateCost / 10000))万/年\(!isCurrentlyPrivate ? "" : " ✓")", style: .default) { [weak self] _ in
            self?.updateEducationSetting(childId: kid.id, stage: stage.stage, isPrivate: true)
        })
        alert.addAction(UIAlertAction(title: "キャンセル", style: .cancel))
        present(alert, animated: true)
    }

    func updateEducationSetting(childId: String, stage: String, isPrivate: Bool) {
        var settings = InputViewController.loadEducationSettings()
        if let idx = settings.firstIndex(where: { $0.childId == childId && $0.stage == stage }) {
            settings[idx] = EducationSetting(childId: childId, stage: stage, isPrivate: isPrivate)
        } else {
            settings.append(EducationSetting(childId: childId, stage: stage, isPrivate: isPrivate))
        }
        InputViewController.saveEducationSettings(settings)
        educationSettings = settings
        tableView.reloadSections(IndexSet(integer: educationSection), with: .none)
    }

    // MARK: - キーボード
    @objc func keyboardWillShow(_ notification: Notification) {
        guard let keyboardFrame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
        tableView.contentInset = UIEdgeInsets(top: 0, left: 0, bottom: keyboardFrame.height + 8, right: 0)
        tableView.scrollIndicatorInsets = tableView.contentInset
        if let activeField = findActiveTextField(), let indexPath = findIndexPath(for: activeField) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                self.tableView.scrollToRow(at: indexPath, at: .bottom, animated: true)
            }
        }
    }

    @objc func keyboardWillHide(_ notification: Notification) {
        tableView.contentInset = .zero
        tableView.scrollIndicatorInsets = .zero
    }

    func findActiveTextField() -> UITextField? {
        for cell in tableView.visibleCells {
            if let c = cell as? ExpenseCell, c.amountField.isFirstResponder { return c.amountField }
        }
        return nil
    }

    func findIndexPath(for textField: UITextField) -> IndexPath? {
        for cell in tableView.visibleCells {
            if let c = cell as? ExpenseCell, c.amountField === textField { return tableView.indexPath(for: c) }
        }
        return nil
    }

    // MARK: - Spring Background
    private func applySpringBackground() {
        let size = UIScreen.main.bounds.size
        let w = size.width; let h = size.height

        // ① 静的ベース（前回「いいですね！」の版をそのまま維持）
        let renderer = UIGraphicsImageRenderer(size: size)
        let img = renderer.image { ctx in
            let cg = ctx.cgContext
            UIColor(red: 1.00, green: 0.98, blue: 0.95, alpha: 1).setFill()
            cg.fill(CGRect(origin: .zero, size: size))
            let orange = UIColor(red: 0.88, green: 0.38, blue: 0.00, alpha: 1)
            let cols = [orange.withAlphaComponent(0.72).cgColor,
                        orange.withAlphaComponent(0.28).cgColor,
                        UIColor.clear.cgColor] as CFArray
            let locs: [CGFloat] = [0, 0.50, 1.0]
            guard let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                        colors: cols, locations: locs) else { return }
            let baseSpots: [(cx: CGFloat, cy: CGFloat, rw: CGFloat, rh: CGFloat)] = [
                (0.10, 0.08, 0.63, 0.27), (0.82, 0.15, 0.60, 0.26),
                (0.38, 0.30, 0.72, 0.30), (0.05, 0.48, 0.57, 0.24),
                (0.92, 0.44, 0.60, 0.26), (0.55, 0.58, 0.69, 0.29),
                (0.18, 0.70, 0.63, 0.26), (0.85, 0.76, 0.60, 0.24),
                (0.42, 0.86, 0.66, 0.27), (0.08, 0.94, 0.54, 0.23),
            ]
            for s in baseSpots {
                let cx = s.cx * size.width; let cy = s.cy * size.height
                let rw = s.rw * size.width; let rh = s.rh * size.height
                cg.saveGState()
                cg.translateBy(x: cx, y: cy)
                cg.scaleBy(x: 1.0, y: rh / rw)
                cg.drawRadialGradient(grad, startCenter: .zero, startRadius: 0,
                    endCenter: .zero, endRadius: rw, options: [])
                cg.restoreGState()
            }
        }
        view.backgroundColor = UIColor(patternImage: img)

        // ② アニメーション層：スケールだけを極めてゆっくり変化（色の濃さ変えず）
        let orange = UIColor(red: 0.88, green: 0.38, blue: 0.00, alpha: 1)
        // (cx, cy, rw, rh, 開始遅延, 周期)
        let animSpots: [(cx: CGFloat, cy: CGFloat, rw: CGFloat, rh: CGFloat,
                         delay: Double, dur: Double)] = [
            (0.12, 0.10, 0.68, 0.29,  0.0, 14.0),
            (0.85, 0.18, 0.62, 0.27,  5.0, 17.0),
            (0.40, 0.35, 0.75, 0.32,  9.0, 12.5),
            (0.06, 0.55, 0.60, 0.25,  2.5, 16.0),
            (0.90, 0.52, 0.64, 0.28,  7.0, 13.5),
            (0.52, 0.65, 0.72, 0.30, 11.0, 15.0),
            (0.20, 0.78, 0.62, 0.26,  4.0, 18.0),
            (0.82, 0.86, 0.60, 0.25,  8.5, 11.5),
        ]
        for (i, s) in animSpots.enumerated() {
            let layer = CAGradientLayer()
            layer.type = .radial
            let fw = s.rw * w; let fh = s.rh * h
            layer.frame = CGRect(x: s.cx * w - fw/2, y: s.cy * h - fh/2,
                                 width: fw, height: fh)
            layer.startPoint = CGPoint(x: 0.5, y: 0.5)
            layer.endPoint   = CGPoint(x: 1.0, y: 1.0)
            // 濃さは静的層と同じ水準で上乗せ
            layer.colors = [
                orange.withAlphaComponent(0.38).cgColor,
                orange.withAlphaComponent(0.14).cgColor,
                UIColor.clear.cgColor,
            ]
            layer.locations = [0, 0.50, 1.0]
            // tableViewより下に挿入
            view.layer.insertSublayer(layer, at: UInt32(i))

            // スケールだけをゆっくり変化（面積が変わる・色は変わらない）
            let scaleAnim = CABasicAnimation(keyPath: "transform.scale")
            scaleAnim.fromValue       = 0.82
            scaleAnim.toValue         = 1.18
            scaleAnim.duration        = s.dur
            scaleAnim.beginTime       = CACurrentMediaTime() + s.delay
            scaleAnim.repeatCount     = .infinity
            scaleAnim.autoreverses    = true
            scaleAnim.timingFunction  = CAMediaTimingFunction(name: .easeInEaseOut)
            layer.add(scaleAnim, forKey: "scale")
        }
    }
}

// MARK: - TableView
extension InputViewController: UITableViewDelegate, UITableViewDataSource {

    func numberOfSections(in tableView: UITableView) -> Int {
        return categoryGroups.count + 3  // 生活費・自動車・住宅・年齢別支出・教育費・イベント
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        return nil
    }

    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        let title: String
        if section < categoryGroups.count { title = categoryGroups[section].title }
        else if section == ageExpenseSection { title = "年齢別支出(今後変化する場合）" }
        else if section == educationSection { title = "教育費" }
        else { title = "イベント関連支出" }

        let container = UIView()
        container.backgroundColor = .clear

        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = UIFont.systemFont(ofSize: 13, weight: .regular)
        titleLabel.textColor = .secondaryLabel
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(titleLabel)

        NSLayoutConstraint.activate([
            titleLabel.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
            titleLabel.centerYAnchor.constraint(equalTo: container.centerYAnchor),
        ])

        return container
    }

    func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        return 32
    }

    func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {

        if section == eventSection {
            return events.isEmpty ? nil : "イベント \(events.count)件"
        }
        return nil
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        if section < categoryGroups.count { return categoryGroups[section].items.count }
        if section == ageExpenseSection { return ageExpenses.count + 1 }
        if section == educationSection { return kids.count * (Child.defaultCosts.count + 1) + 1 }
        return events.count + 1
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {

        // 支出カテゴリ
        if indexPath.section < categoryGroups.count {
            let cell = tableView.dequeueReusableCell(withIdentifier: "ExpenseCell", for: indexPath) as! ExpenseCell
            let item = categoryGroups[indexPath.section].items[indexPath.row]
            let amount = InputViewController.loadExpense(category: item.name)
            cell.configure(category: item, amount: amount)
            cell.onAmountChanged = { [weak self] newAmount in
                InputViewController.saveExpense(category: item.name, amount: newAmount)
                self?.updateTotals()
            }
            cell.onInfoTapped = { [weak self] in
                guard let self = self, let tip = TipsData.tip(for: item.name) else { return }
                let alert = UIAlertController(title: "ⓘ \(item.name)", message: tip.info, preferredStyle: .alert)
                alert.addAction(UIAlertAction(title: "OK", style: .default))
                self.present(alert, animated: true)
            }
            cell.onAverageTapped = { [weak self] in
                guard let self = self, let tip = TipsData.tip(for: item.name) else { return }
                let alert = UIAlertController(title: "≈ \(item.name)の平均", message: "\(tip.average)\n\n出典：\(tip.source)", preferredStyle: .alert)
                alert.addAction(UIAlertAction(title: "OK", style: .default))
                self.present(alert, animated: true)
            }
            return cell
        }

        // 年齢別支出
        if indexPath.section == ageExpenseSection {
            if indexPath.row < ageExpenses.count {
                let item = ageExpenses[indexPath.row]
                let cell = UITableViewCell(style: .value1, reuseIdentifier: nil)
                cell.textLabel?.text = "\(item.age)歳〜"
                cell.textLabel?.textColor = .secondaryLabel
                cell.textLabel?.font = UIFont.systemFont(ofSize: 15)
                cell.detailTextLabel?.text = "月¥\(Int(item.monthlyAmount / 10000))万円"
                cell.detailTextLabel?.font = UIFont.boldSystemFont(ofSize: 15)
                cell.detailTextLabel?.textColor = .systemRed
                cell.accessoryType = .disclosureIndicator
                return cell
            }
            let cell = tableView.dequeueReusableCell(withIdentifier: "AddCell", for: indexPath)
            var config = cell.defaultContentConfiguration()
            config.text = "＋ 年齢別支出を追加"
            config.textProperties.color = .systemBlue
            config.textProperties.alignment = .center
            cell.contentConfiguration = config
            return cell
        }

        // 教育費
        if indexPath.section == educationSection {
            let rowsPerChild = Child.defaultCosts.count + 1
            let addButtonRow = kids.count * rowsPerChild
            if indexPath.row == addButtonRow {
                let cell = tableView.dequeueReusableCell(withIdentifier: "AddCell", for: indexPath)
                var config = cell.defaultContentConfiguration()
                config.text = "＋ 子供を追加"
                config.textProperties.color = .systemBlue
                config.textProperties.alignment = .center
                cell.contentConfiguration = config
                return cell
            }
            let kidIndex = indexPath.row / rowsPerChild
            let rowInChild = indexPath.row % rowsPerChild
            let kid = kids[kidIndex]
            if rowInChild == 0 {
                let cell = UITableViewCell(style: .value1, reuseIdentifier: nil)
                cell.textLabel?.text = "👶 \(kid.name)（現在\(kid.currentAge)歳）"
                cell.textLabel?.font = UIFont.boldSystemFont(ofSize: 15)
                cell.accessoryType = .disclosureIndicator
                cell.backgroundColor = .secondarySystemGroupedBackground
                return cell
            }
            let stageIndex = rowInChild - 1
            let stageDef = Child.defaultCosts[stageIndex]
            let setting = educationSettings.first(where: { $0.childId == kid.id && $0.stage == stageDef.stage })
            let isPrivate = setting?.isPrivate ?? false
            let cell = tableView.dequeueReusableCell(withIdentifier: "EducationChildCell", for: indexPath) as! EducationChildCell
            cell.configure(
                stage: stageDef.stage,
                ageRange: "\(stageDef.ageRange.lowerBound)〜\(stageDef.ageRange.upperBound)歳",
                isPrivate: isPrivate,
                publicCost: stageDef.publicCost,
                privateCost: stageDef.privateCost
            )
            cell.onPublicTapped = { [weak self] in
                self?.updateEducationSetting(childId: kid.id, stage: stageDef.stage, isPrivate: false)
            }
            cell.onPrivateTapped = { [weak self] in
                self?.updateEducationSetting(childId: kid.id, stage: stageDef.stage, isPrivate: true)
            }
            return cell
        }

        // イベント
        if indexPath.row == events.count {
            let cell = tableView.dequeueReusableCell(withIdentifier: "AddCell", for: indexPath)
            var config = cell.defaultContentConfiguration()
            config.text = "＋ イベントを追加"
            config.textProperties.color = .systemBlue
            config.textProperties.alignment = .center
            cell.contentConfiguration = config
            return cell
        }
        let cell = tableView.dequeueReusableCell(withIdentifier: "EventCell", for: indexPath) as! EventCell
        let color = GraphViewController.eventColors[indexPath.row % GraphViewController.eventColors.count]
        cell.configure(event: events[indexPath.row], color: color)
        return cell
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        if indexPath.section == educationSection {
            let rowsPerChild = Child.defaultCosts.count + 1
            if indexPath.row % rowsPerChild != 0 { return 68 } // 教育費ステージ行
        }
        return 60
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)

        if indexPath.section < categoryGroups.count {
            let item = categoryGroups[indexPath.section].items[indexPath.row]
            guard item.isCustomDivider else { return }
            let alert = UIAlertController(title: "何年に1回？", message: "周期を入力してください", preferredStyle: .alert)
            alert.addTextField { tf in
                tf.keyboardType = .numberPad
                tf.text = "\(InputViewController.loadDivider(category: item.name) / 12)"
                tf.placeholder = "例：10"
            }
            alert.addAction(UIAlertAction(title: "キャンセル", style: .cancel))
            alert.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
                if let text = alert.textFields?.first?.text, let years = Int(text), years > 0 {
                    InputViewController.saveDivider(category: item.name, months: years * 12)
                    self?.tableView.reloadRows(at: [indexPath], with: .none)
                    self?.updateTotals()
                }
            })
            present(alert, animated: true)
            return
        }

        if indexPath.section == ageExpenseSection {
            if indexPath.row < ageExpenses.count {
                showAgeExpenseAlert(editing: ageExpenses[indexPath.row])
            } else {
                showAgeExpenseAlert()
            }
            return
        }

        if indexPath.section == educationSection {
            let rowsPerChild = Child.defaultCosts.count + 1
            let addButtonRow = kids.count * rowsPerChild
            if indexPath.row == addButtonRow { showAddChildAlert(); return }
            let kidIndex = indexPath.row / rowsPerChild
            let rowInChild = indexPath.row % rowsPerChild
            let kid = kids[kidIndex]
            if rowInChild == 0 { showAddChildAlert(editing: kid); return }
            return // ステージ行はボタンで操作するためタップ不要
        }

        if indexPath.row == events.count {
            showAddEventAlert()
        } else {
            showAddEventAlert(editing: events[indexPath.row])
        }
    }

    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        if indexPath.section == ageExpenseSection && editingStyle == .delete && indexPath.row < ageExpenses.count {
            ageExpenses.remove(at: indexPath.row)
            InputViewController.saveAgeExpenses(ageExpenses)
            tableView.deleteRows(at: [indexPath], with: .automatic)
            return
        }
        if indexPath.section == educationSection && editingStyle == .delete {
            let rowsPerChild = Child.defaultCosts.count + 1
            if indexPath.row % rowsPerChild == 0 {
                let kidIndex = indexPath.row / rowsPerChild
                let kid = kids[kidIndex]
                kids.remove(at: kidIndex)
                InputViewController.saveChildren(kids)
                educationSettings = educationSettings.filter { $0.childId != kid.id }
                InputViewController.saveEducationSettings(educationSettings)
                tableView.reloadSections(IndexSet(integer: educationSection), with: .automatic)
            }
            return
        }
        guard indexPath.section == eventSection, editingStyle == .delete, indexPath.row < events.count else { return }
        events.remove(at: indexPath.row)
        InputViewController.saveEvents(events)
        tableView.deleteRows(at: [indexPath], with: .automatic)
    }

    func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool {
        if indexPath.section == ageExpenseSection { return indexPath.row < ageExpenses.count }
        if indexPath.section == educationSection {
            let rowsPerChild = Child.defaultCosts.count + 1
            return indexPath.row % rowsPerChild == 0 && indexPath.row < kids.count * rowsPerChild
        }
        return indexPath.section == eventSection && indexPath.row < events.count
    }
}

// MARK: - ExpenseCell
class ExpenseCell: UITableViewCell {

    var onAmountChanged: ((Double) -> Void)?
    var onInfoTapped: (() -> Void)?
    var onAverageTapped: (() -> Void)?

    let categoryLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 16)
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    let subLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 11)
        label.textColor = .systemGray
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    let infoButton: UIButton = {
        let btn = UIButton(type: .system)
        btn.setTitle("ⓘ", for: .normal)
        btn.titleLabel?.font = UIFont.systemFont(ofSize: 13)
        btn.setTitleColor(.systemBlue, for: .normal)
        btn.translatesAutoresizingMaskIntoConstraints = false
        return btn
    }()

    let avgButton: UIButton = {
        let btn = UIButton(type: .system)
        btn.setTitle("≈", for: .normal)
        btn.titleLabel?.font = UIFont.boldSystemFont(ofSize: 13)
        btn.setTitleColor(.systemGreen, for: .normal)
        btn.translatesAutoresizingMaskIntoConstraints = false
        return btn
    }()

    let amountField: UITextField = {
        let tf = UITextField()
        tf.keyboardType = .decimalPad
        tf.textAlignment = .right
        tf.placeholder = "0"
        tf.font = UIFont.boldSystemFont(ofSize: 18)
        tf.borderStyle = .roundedRect
        tf.backgroundColor = .secondarySystemGroupedBackground
        tf.translatesAutoresizingMaskIntoConstraints = false
        return tf
    }()

    let yenLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 16)
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        contentView.addSubview(categoryLabel)
        contentView.addSubview(subLabel)
        contentView.addSubview(infoButton)
        contentView.addSubview(avgButton)
        contentView.addSubview(amountField)
        contentView.addSubview(yenLabel)

        NSLayoutConstraint.activate([
            categoryLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            categoryLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 10),

            infoButton.leadingAnchor.constraint(equalTo: categoryLabel.trailingAnchor, constant: 4),
            infoButton.centerYAnchor.constraint(equalTo: categoryLabel.centerYAnchor),
            infoButton.widthAnchor.constraint(equalToConstant: 22),
            infoButton.heightAnchor.constraint(equalToConstant: 22),

            avgButton.leadingAnchor.constraint(equalTo: infoButton.trailingAnchor, constant: 2),
            avgButton.centerYAnchor.constraint(equalTo: categoryLabel.centerYAnchor),
            avgButton.widthAnchor.constraint(equalToConstant: 22),
            avgButton.heightAnchor.constraint(equalToConstant: 22),

            subLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            subLabel.topAnchor.constraint(equalTo: categoryLabel.bottomAnchor, constant: 2),

            yenLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            yenLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            amountField.trailingAnchor.constraint(equalTo: yenLabel.leadingAnchor, constant: -4),
            amountField.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            amountField.widthAnchor.constraint(equalToConstant: 120),
        ])

        infoButton.addTarget(self, action: #selector(infoTapped), for: .touchUpInside)
        avgButton.addTarget(self, action: #selector(avgTapped), for: .touchUpInside)

        let toolbar = UIToolbar()
        toolbar.sizeToFit()
        let doneButton = UIBarButtonItem(title: "完了", style: .done, target: self, action: #selector(doneButtonTapped))
        let space = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
        toolbar.items = [space, doneButton]
        amountField.inputAccessoryView = toolbar
        amountField.addTarget(self, action: #selector(amountChanged), for: .editingChanged)
    }

    required init?(coder: NSCoder) { fatalError() }

    func configure(category: ExpenseCategory, amount: Double) {
        categoryLabel.text = category.name
        amountField.text = amount > 0 ? formatNumber(amount) : ""
        if category.isCustomDivider {
            let years = InputViewController.loadDivider(category: category.name) / 12
            yenLabel.text = "円"
            subLabel.text = "→ \(years)年に1回　月割：¥\(Int(category.monthlyAmount).formatted())"
        } else {
            switch category.divider {
            case 1:  yenLabel.text = "円/月"; subLabel.text = ""
            case 12: yenLabel.text = "円/年"; subLabel.text = "→ 月割：¥\(Int(category.monthlyAmount).formatted())"
            case 24: yenLabel.text = "円/2年"; subLabel.text = "→ 月割：¥\(Int(category.monthlyAmount).formatted())"
            default: yenLabel.text = "円"; subLabel.text = ""
            }
        }
        infoButton.isHidden = TipsData.tip(for: category.name) == nil
        avgButton.isHidden = TipsData.tip(for: category.name) == nil
    }

    func formatNumber(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        return formatter.string(from: NSNumber(value: Int(value))) ?? "\(Int(value))"
    }

    @objc func infoTapped() { onInfoTapped?() }
    @objc func avgTapped() { onAverageTapped?() }

    @objc func amountChanged() {
        let raw = amountField.text?.replacingOccurrences(of: ",", with: "") ?? ""
        let amount = Double(raw) ?? 0
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        if let formatted = formatter.string(from: NSNumber(value: Int(amount))) {
            amountField.text = amount > 0 ? formatted : (raw.isEmpty ? "" : raw)
        }
        onAmountChanged?(amount)
    }

    @objc func doneButtonTapped() { amountField.resignFirstResponder() }
}

// MARK: - EducationChildCell
class EducationChildCell: UITableViewCell {

    var onPublicTapped: (() -> Void)?
    var onPrivateTapped: (() -> Void)?

    let stageLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 15)
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    let ageLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 11)
        label.textColor = .systemGray
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    let amountLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.boldSystemFont(ofSize: 14)
        label.textColor = .systemPurple
        label.textAlignment = .right
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    let publicButton: UIButton = {
        let btn = UIButton(type: .system)
        btn.setTitle("公立", for: .normal)
        btn.titleLabel?.font = UIFont.boldSystemFont(ofSize: 12)
        btn.layer.cornerRadius = 6
        btn.layer.borderWidth = 1.5
        btn.translatesAutoresizingMaskIntoConstraints = false
        return btn
    }()

    let privateButton: UIButton = {
        let btn = UIButton(type: .system)
        btn.setTitle("私立", for: .normal)
        btn.titleLabel?.font = UIFont.boldSystemFont(ofSize: 12)
        btn.layer.cornerRadius = 6
        btn.layer.borderWidth = 1.5
        btn.translatesAutoresizingMaskIntoConstraints = false
        return btn
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none
        contentView.addSubview(stageLabel)
        contentView.addSubview(ageLabel)
        contentView.addSubview(publicButton)
        contentView.addSubview(privateButton)
        contentView.addSubview(amountLabel)

        NSLayoutConstraint.activate([
            stageLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 32),
            stageLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 10),

            ageLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 32),
            ageLabel.topAnchor.constraint(equalTo: stageLabel.bottomAnchor, constant: 2),

            amountLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12),
            amountLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            amountLabel.widthAnchor.constraint(equalToConstant: 90),

            privateButton.trailingAnchor.constraint(equalTo: amountLabel.leadingAnchor, constant: -8),
            privateButton.centerYAnchor.constraint(equalTo: contentView.centerYAnchor, constant: 14),
            privateButton.widthAnchor.constraint(equalToConstant: 44),
            privateButton.heightAnchor.constraint(equalToConstant: 24),

            publicButton.trailingAnchor.constraint(equalTo: amountLabel.leadingAnchor, constant: -8),
            publicButton.centerYAnchor.constraint(equalTo: contentView.centerYAnchor, constant: -14),
            publicButton.widthAnchor.constraint(equalToConstant: 44),
            publicButton.heightAnchor.constraint(equalToConstant: 24),
        ])

        publicButton.addTarget(self, action: #selector(publicTapped), for: .touchUpInside)
        privateButton.addTarget(self, action: #selector(privateTapped), for: .touchUpInside)
    }

    required init?(coder: NSCoder) { fatalError() }

    func configure(stage: String, ageRange: String, isPrivate: Bool, publicCost: Double, privateCost: Double) {
        stageLabel.text = stage
        ageLabel.text = ageRange
        amountLabel.text = "¥\(Int((isPrivate ? privateCost : publicCost) / 10000))万/年"
        amountLabel.textColor = isPrivate ? .systemGreen : .systemBlue  // ← この行を追加・変更

        if isPrivate {
            // 私立選択中
            privateButton.backgroundColor = .systemGreen
            privateButton.setTitleColor(.white, for: .normal)
            privateButton.layer.borderColor = UIColor.systemGreen.cgColor

            publicButton.backgroundColor = .clear
            publicButton.setTitleColor(.systemBlue, for: .normal)
            publicButton.layer.borderColor = UIColor.systemBlue.cgColor
        } else {
            // 公立選択中
            publicButton.backgroundColor = .systemBlue
            publicButton.setTitleColor(.white, for: .normal)
            publicButton.layer.borderColor = UIColor.systemBlue.cgColor

            privateButton.backgroundColor = .clear
            privateButton.setTitleColor(.systemGreen, for: .normal)
            privateButton.layer.borderColor = UIColor.systemGreen.cgColor
        }
    }

    @objc func publicTapped() { onPublicTapped?() }
    @objc func privateTapped() { onPrivateTapped?() }
}

// MARK: - EventCell
class EventCell: UITableViewCell {

    let nameLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 16)
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    let detailLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 11)
        label.textColor = .systemGray
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    let amountLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.boldSystemFont(ofSize: 18)
        label.textAlignment = .right
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        contentView.addSubview(nameLabel)
        contentView.addSubview(detailLabel)
        contentView.addSubview(amountLabel)

        NSLayoutConstraint.activate([
            nameLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            nameLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 10),
            detailLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            detailLabel.topAnchor.constraint(equalTo: nameLabel.bottomAnchor, constant: 2),
            amountLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            amountLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            amountLabel.widthAnchor.constraint(equalToConstant: 160),
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    func configure(event: EventItem, color: UIColor = .systemOrange) {
        nameLabel.text = event.name
        nameLabel.textColor = color
        amountLabel.textColor = color
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        let amountStr = formatter.string(from: NSNumber(value: Int(event.amount))) ?? "\(Int(event.amount))"
        let startStr = event.startAge > 0 ? "\(event.startAge)歳〜 " : ""
        detailLabel.text = "\(startStr)\(event.years)年に1回"
        amountLabel.text = "¥\(amountStr)"
    }
}
