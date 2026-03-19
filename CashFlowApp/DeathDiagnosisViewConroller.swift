import UIKit

class DeathDiagnosisViewController: UIViewController {

    // MARK: - データ
    var diagnosisExpenses: [String: Double] = [:]
    var diagnosisIncomes: [String: Double] = [:]
    var currentAsset: Double = 0
    var lifeInsurance: Double = 0
    var otherDebt: Double = 0

    // InputViewControllerと同じカテゴリグループ定義（年齢別支出を除く）
    let categoryGroups: [(title: String, items: [ExpenseCategory])] = [
        ("生活費", [
            ExpenseCategory(name: "食費",              divider: 1,  group: "生活費"),
            ExpenseCategory(name: "光熱費",             divider: 1,  group: "生活費"),
            ExpenseCategory(name: "通信費",             divider: 1,  group: "生活費"),
            ExpenseCategory(name: "雑費",               divider: 1,  group: "生活費"),
            ExpenseCategory(name: "小遣い",             divider: 1,  group: "生活費"),
            ExpenseCategory(name: "使途不明金",         divider: 1,  group: "生活費"),
        ]),
        ("自動車関連", [
            ExpenseCategory(name: "ガソリン代",         divider: 1,  group: "自動車関連"),
            ExpenseCategory(name: "車検",               divider: 24, group: "自動車関連"),
            ExpenseCategory(name: "保険（自動車）",     divider: 12, group: "自動車関連"),
            ExpenseCategory(name: "自動車税",           divider: 12, group: "自動車関連"),
        ]),
        ("住宅関連", [
            ExpenseCategory(name: "家賃・ローン",               divider: 1,  group: "住宅関連"),
            ExpenseCategory(name: "管理費・修繕積立金",         divider: 1,  group: "住宅関連"),
            ExpenseCategory(name: "固定資産税",                 divider: 12, group: "住宅関連"),
            ExpenseCategory(name: "リフォーム代",               divider: 12, group: "住宅関連", isCustomDivider: true),
        ])
    ]

    // 収入カテゴリ
    let incomeCategories = ["給与・月収", "ボーナス", "副業収入", "その他収入"]

    // イベント（動的取得）
    var expenseEvents: [EventItem] = []

    // MARK: - UI
    let segmentControl: UISegmentedControl = {
        let sc = UISegmentedControl(items: ["遺族の支出", "遺族の収入"])
        sc.selectedSegmentIndex = 0
        sc.translatesAutoresizingMaskIntoConstraints = false
        return sc
    }()

    let tableView: UITableView = {
        let tv = UITableView(frame: .zero, style: .insetGrouped)
        tv.translatesAutoresizingMaskIntoConstraints = false
        return tv
    }()

    let resultButton: UIButton = {
        let btn = UIButton(type: .system)
        btn.setTitle("キャッシュフローを見る", for: .normal)
        btn.titleLabel?.font = UIFont.boldSystemFont(ofSize: 18)
        btn.backgroundColor = .systemOrange
        btn.setTitleColor(.white, for: .normal)
        btn.layer.cornerRadius = 12
        btn.translatesAutoresizingMaskIntoConstraints = false
        return btn
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        setOrangeTitleView("死亡診断")
        view.backgroundColor = .systemGroupedBackground

        // イベント取得
        expenseEvents = InputViewController.loadEvents()

        // 現在の支出をデフォルト値としてコピー（月額ベースで保存）
        for group in categoryGroups {
            for item in group.items {
                diagnosisExpenses[item.name] = InputViewController.loadExpense(category: item.name)
            }
        }

        // イベント支出もデフォルト値としてコピー
        for event in expenseEvents {
            diagnosisExpenses[event.name] = event.amount
        }

        // 現在の収入をデフォルト値としてコピー
        for cat in incomeCategories {
            diagnosisIncomes[cat] = IncomeViewController.loadIncome(category: cat)
        }

        // 遺族年金を自動反映（概算75%）
        let pension = IncomeViewController.estimatedYearlyPension()
        diagnosisIncomes["遺族年金（自動）"] = pension.total * 0.75 / 12

        // 現在資産をデフォルト
        currentAsset = ForecastViewController.loadCurrentAsset()

        setupUI()
    }

    func setupUI() {
        view.addSubview(segmentControl)
        view.addSubview(tableView)
        view.addSubview(resultButton)

        NSLayoutConstraint.activate([
            segmentControl.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            segmentControl.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            segmentControl.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            resultButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
            resultButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            resultButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            resultButton.heightAnchor.constraint(equalToConstant: 52),

            tableView.topAnchor.constraint(equalTo: segmentControl.bottomAnchor, constant: 12),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: resultButton.topAnchor, constant: -12),
        ])

        segmentControl.addTarget(self, action: #selector(segmentChanged), for: .valueChanged)
        resultButton.addTarget(self, action: #selector(showCashFlow), for: .touchUpInside)

        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(DeathExpenseCell.self, forCellReuseIdentifier: "DeathExpenseCell")
        tableView.register(DiagnosisInputCell.self, forCellReuseIdentifier: "DiagnosisInputCell")
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "BasicCell")

        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillShow(_:)), name: UIResponder.keyboardWillShowNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillHide(_:)), name: UIResponder.keyboardWillHideNotification, object: nil)
    }

    @objc func segmentChanged() {
        tableView.reloadData()
    }

    @objc func keyboardWillShow(_ notification: Notification) {
        guard let keyboardFrame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
        tableView.contentInset = UIEdgeInsets(top: 0, left: 0, bottom: keyboardFrame.height + 8, right: 0)
    }

    @objc func keyboardWillHide(_ notification: Notification) {
        tableView.contentInset = .zero
    }

    // 月支出合計を計算
    func totalMonthlyExpense() -> Double {
        var total: Double = 0
        for group in categoryGroups {
            for item in group.items {
                let amount = diagnosisExpenses[item.name] ?? 0
                let divider = item.isCustomDivider
                    ? InputViewController.loadDivider(category: item.name)
                    : item.divider
                total += amount / Double(max(divider, 1))
            }
        }
        return total
    }

    @objc func showCashFlow() {
        let vc = DeathCashFlowViewController()
        vc.currentAsset = currentAsset + lifeInsurance - otherDebt
        vc.monthlyExpense = totalMonthlyExpense()
        vc.monthlyIncome = diagnosisIncomes.values.reduce(0, +)
        vc.expenseEvents = expenseEvents
        vc.diagnosisExpenses = diagnosisExpenses
        navigationController?.pushViewController(vc, animated: true)
    }
}

// MARK: - TableView
extension DeathDiagnosisViewController: UITableViewDelegate, UITableViewDataSource {

    func numberOfSections(in tableView: UITableView) -> Int {
        if segmentControl.selectedSegmentIndex == 0 {
            // 資産セクション + カテゴリグループ数 + イベントセクション
            return 1 + categoryGroups.count + (expenseEvents.isEmpty ? 0 : 1)
        } else {
            return 2
        }
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        if segmentControl.selectedSegmentIndex == 0 {
            if section == 0 { return "初期資産・負債" }
            let groupIndex = section - 1
            if groupIndex < categoryGroups.count {
                return categoryGroups[groupIndex].title
            }
            return "イベント関連支出"
        } else {
            return section == 0 ? "遺族年金（自動計算）" : "遺族の月収入"
        }
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        if segmentControl.selectedSegmentIndex == 0 {
            if section == 0 { return 3 }
            let groupIndex = section - 1
            if groupIndex < categoryGroups.count {
                return categoryGroups[groupIndex].items.count
            }
            return expenseEvents.count
        } else {
            return section == 0 ? 1 : incomeCategories.count
        }
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {

        if segmentControl.selectedSegmentIndex == 0 {
            // 資産セクション
            if indexPath.section == 0 {
                let cell = tableView.dequeueReusableCell(withIdentifier: "DiagnosisInputCell", for: indexPath) as! DiagnosisInputCell
                switch indexPath.row {
                case 0:
                    cell.configure(title: "現在の資産", unit: "万円", value: currentAsset / 10000)
                    cell.onValueChanged = { [weak self] val in self?.currentAsset = val * 10000 }
                case 1:
                    cell.configure(title: "生命保険受取額", unit: "万円", value: lifeInsurance / 10000)
                    cell.onValueChanged = { [weak self] val in self?.lifeInsurance = val * 10000 }
                case 2:
                    cell.configure(title: "その他負債", unit: "万円", value: otherDebt / 10000)
                    cell.onValueChanged = { [weak self] val in self?.otherDebt = val * 10000 }
                default: break
                }
                return cell
            }

            // 支出カテゴリグループ
            let groupIndex = indexPath.section - 1
            if groupIndex < categoryGroups.count {
                let item = categoryGroups[groupIndex].items[indexPath.row]
                let amount = diagnosisExpenses[item.name] ?? 0
                let cell = tableView.dequeueReusableCell(withIdentifier: "DeathExpenseCell", for: indexPath) as! DeathExpenseCell
                cell.configure(category: item, amount: amount)
                cell.onAmountChanged = { [weak self] newAmount in
                    self?.diagnosisExpenses[item.name] = newAmount
                }
                return cell
            }

            // イベントセクション
            let event = expenseEvents[indexPath.row]
            let cell = tableView.dequeueReusableCell(withIdentifier: "DiagnosisInputCell", for: indexPath) as! DiagnosisInputCell
            cell.configure(title: event.name, unit: "円/回", value: diagnosisExpenses[event.name] ?? event.amount)
            cell.onValueChanged = { [weak self] val in self?.diagnosisExpenses[event.name] = val }
            return cell

        } else {
            // 収入タブ
            if indexPath.section == 0 {
                let cell = tableView.dequeueReusableCell(withIdentifier: "BasicCell", for: indexPath)
                let pension = IncomeViewController.estimatedYearlyPension()
                let monthlyPension = pension.total * 0.75 / 12
                cell.textLabel?.text = "遺族年金（概算75%）"
                cell.detailTextLabel?.text = "¥\(Int(monthlyPension).formatted())円/月"
                cell.selectionStyle = .none
                return cell
            } else {
                let cat = incomeCategories[indexPath.row]
                let cell = tableView.dequeueReusableCell(withIdentifier: "DiagnosisInputCell", for: indexPath) as! DiagnosisInputCell
                cell.configure(title: cat, unit: "円/月", value: diagnosisIncomes[cat] ?? 0)
                cell.onValueChanged = { [weak self] val in self?.diagnosisIncomes[cat] = val }
                return cell
            }
        }
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat { return 60 }
}

// MARK: - DeathExpenseCell（InputViewControllerのExpenseCellと同じスタイル）
class DeathExpenseCell: UITableViewCell {

    var onAmountChanged: ((Double) -> Void)?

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
        selectionStyle = .none
        contentView.addSubview(categoryLabel)
        contentView.addSubview(subLabel)
        contentView.addSubview(amountField)
        contentView.addSubview(yenLabel)

        NSLayoutConstraint.activate([
            categoryLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            categoryLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 10),
            subLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            subLabel.topAnchor.constraint(equalTo: categoryLabel.bottomAnchor, constant: 2),
            yenLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            yenLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            amountField.trailingAnchor.constraint(equalTo: yenLabel.leadingAnchor, constant: -4),
            amountField.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            amountField.widthAnchor.constraint(equalToConstant: 120),
        ])

        let toolbar = UIToolbar()
        toolbar.sizeToFit()
        let done = UIBarButtonItem(title: "完了", style: .done, target: self, action: #selector(doneTapped))
        let space = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
        toolbar.items = [space, done]
        amountField.inputAccessoryView = toolbar
        amountField.addTarget(self, action: #selector(amountChanged), for: .editingChanged)
    }

    required init?(coder: NSCoder) { fatalError() }

    func configure(category: ExpenseCategory, amount: Double) {
        categoryLabel.text = category.name
        amountField.text = amount > 0 ? "\(Int(amount))" : ""

        if category.isCustomDivider {
            let years = InputViewController.loadDivider(category: category.name) / 12
            yenLabel.text = "円"
            subLabel.text = "→ \(years)年ごと  月割：¥\(Int(category.monthlyAmount).formatted())"
        } else {
            switch category.divider {
            case 1:  yenLabel.text = "円/月"; subLabel.text = ""
            case 12: yenLabel.text = "円/年"; subLabel.text = "→ 月割：¥\(Int(category.monthlyAmount).formatted())"
            case 24: yenLabel.text = "円/2年"; subLabel.text = "→ 月割：¥\(Int(category.monthlyAmount).formatted())"
            default: yenLabel.text = "円"; subLabel.text = ""
            }
        }
    }

    @objc func amountChanged() {
        let val = Double(amountField.text?.replacingOccurrences(of: ",", with: "") ?? "") ?? 0
        onAmountChanged?(val)
    }

    @objc func doneTapped() { amountField.resignFirstResponder() }
}

// MARK: - DiagnosisInputCell
class DiagnosisInputCell: UITableViewCell {

    var onValueChanged: ((Double) -> Void)?

    let titleLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 15)
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    let amountField: UITextField = {
        let tf = UITextField()
        tf.keyboardType = .decimalPad
        tf.textAlignment = .right
        tf.font = UIFont.boldSystemFont(ofSize: 16)
        tf.borderStyle = .roundedRect
        tf.backgroundColor = .secondarySystemGroupedBackground
        tf.translatesAutoresizingMaskIntoConstraints = false
        return tf
    }()

    let unitLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 13)
        label.textColor = .secondaryLabel
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none
        contentView.addSubview(titleLabel)
        contentView.addSubview(amountField)
        contentView.addSubview(unitLabel)

        NSLayoutConstraint.activate([
            titleLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            titleLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            titleLabel.widthAnchor.constraint(equalToConstant: 160),

            unitLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12),
            unitLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),

            amountField.trailingAnchor.constraint(equalTo: unitLabel.leadingAnchor, constant: -6),
            amountField.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            amountField.widthAnchor.constraint(equalToConstant: 120),
        ])

        let toolbar = UIToolbar()
        toolbar.sizeToFit()
        let done = UIBarButtonItem(title: "完了", style: .done, target: self, action: #selector(doneTapped))
        let space = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
        toolbar.items = [space, done]
        amountField.inputAccessoryView = toolbar
        amountField.addTarget(self, action: #selector(valueChanged), for: .editingChanged)
    }

    required init?(coder: NSCoder) { fatalError() }

    func configure(title: String, unit: String, value: Double) {
        titleLabel.text = title
        unitLabel.text = unit
        amountField.text = value > 0 ? "\(Int(value))" : ""
        amountField.placeholder = "0"
    }

    @objc func valueChanged() {
        let val = Double(amountField.text ?? "") ?? 0
        onValueChanged?(val)
    }

    @objc func doneTapped() { amountField.resignFirstResponder() }
}

// MARK: - 死亡後キャッシュフロー表
class DeathCashFlowViewController: UIViewController {

    struct CashFlowRow {
        let age: Int
        let income: Double
        let expense: Double
        let eventExpense: Double
        let balance: Double
        let totalAsset: Double
    }

    var currentAsset: Double = 0
    var monthlyExpense: Double = 0
    var monthlyIncome: Double = 0
    var expenseEvents: [EventItem] = []
    var diagnosisExpenses: [String: Double] = [:]

    var rows: [CashFlowRow] = []
    let columns = ["年齢", "収入", "支出", "イベント", "収支", "累計資産"]
    let rowHeight: CGFloat = 44

    let scrollView: UIScrollView = {
        let sv = UIScrollView()
        sv.translatesAutoresizingMaskIntoConstraints = false
        sv.showsHorizontalScrollIndicator = true
        sv.showsVerticalScrollIndicator = true
        return sv
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        setOrangeTitleView("死亡後キャッシュフロー")
        view.backgroundColor = .systemBackground
        buildData()
        setupUI()
    }

    func buildData() {
        let currentAge = IncomeViewController.loadCurrentAge()
        let endAge = 88
        var asset = currentAsset

        for i in 0..<max(endAge - currentAge, 1) {
            let age = currentAge + i
            let yearlyIncome = monthlyIncome * 12
            let yearlyExpense = monthlyExpense * 12

            var eventExpense: Double = 0
            for event in expenseEvents {
                let start = event.startAge > 0 ? event.startAge : currentAge
                let amount = diagnosisExpenses[event.name] ?? event.amount
                if age >= start && event.years > 0 && (age - start) % event.years == 0 {
                    eventExpense += amount
                }
            }

            let balance = yearlyIncome - yearlyExpense - eventExpense
            asset += balance

            rows.append(CashFlowRow(
                age: age,
                income: yearlyIncome,
                expense: yearlyExpense,
                eventExpense: eventExpense,
                balance: balance,
                totalAsset: asset
            ))
        }
    }

    func setupUI() {
        let screenWidth = UIScreen.main.bounds.width
        let colWidth = floor(screenWidth / CGFloat(columns.count))
        let totalWidth = colWidth * CGFloat(columns.count)
        let totalHeight = CGFloat(rows.count) * rowHeight

        let fixedHeader = UIView()
        fixedHeader.translatesAutoresizingMaskIntoConstraints = false
        fixedHeader.backgroundColor = .systemGray5
        view.addSubview(fixedHeader)

        for (i, col) in columns.enumerated() {
            let label = UILabel(frame: CGRect(x: CGFloat(i) * colWidth, y: 0, width: colWidth, height: rowHeight))
            label.text = col
            label.font = UIFont.boldSystemFont(ofSize: 11)
            label.textAlignment = .center
            fixedHeader.addSubview(label)
            if i < columns.count - 1 {
                let line = UIView(frame: CGRect(x: CGFloat(i + 1) * colWidth - 0.5, y: 4, width: 0.5, height: rowHeight - 8))
                line.backgroundColor = .systemGray3
                fixedHeader.addSubview(line)
            }
        }

        view.addSubview(scrollView)

        NSLayoutConstraint.activate([
            fixedHeader.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            fixedHeader.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            fixedHeader.widthAnchor.constraint(equalToConstant: totalWidth),
            fixedHeader.heightAnchor.constraint(equalToConstant: rowHeight),

            scrollView.topAnchor.constraint(equalTo: fixedHeader.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
        ])

        scrollView.contentSize = CGSize(width: totalWidth, height: totalHeight)

        for (rowIdx, row) in rows.enumerated() {
            let y = CGFloat(rowIdx) * rowHeight
            let bg = UIView(frame: CGRect(x: 0, y: y, width: totalWidth, height: rowHeight))
            bg.backgroundColor = rowIdx % 2 == 0 ? .systemBackground : .secondarySystemBackground
            scrollView.addSubview(bg)

            let values: [String] = [
                "\(row.age)歳",
                "¥\(Int(row.income / 10000))万",
                "¥\(Int(row.expense / 10000))万",
                row.eventExpense > 0 ? "¥\(Int(row.eventExpense / 10000))万" : "-",
                "¥\(Int(row.balance / 10000))万",
                "¥\(Int(row.totalAsset / 10000))万",
            ]

            for (colIdx, val) in values.enumerated() {
                let label = UILabel(frame: CGRect(x: CGFloat(colIdx) * colWidth + 2, y: 0, width: colWidth - 4, height: rowHeight))
                label.text = val
                label.font = colIdx == 0 ? UIFont.boldSystemFont(ofSize: 11) : UIFont.systemFont(ofSize: 11)
                label.textAlignment = colIdx == 0 ? .center : .right
                label.adjustsFontSizeToFitWidth = true
                label.minimumScaleFactor = 0.7
                if colIdx == 4 {
                    label.textColor = row.balance >= 0 ? .systemBlue : .systemRed
                } else if colIdx == 5 {
                    label.textColor = row.totalAsset >= 0 ? .label : .systemRed
                }
                bg.addSubview(label)
                if colIdx < values.count - 1 {
                    let line = UIView(frame: CGRect(x: CGFloat(colIdx + 1) * colWidth - 0.5, y: 4, width: 0.5, height: rowHeight - 8))
                    line.backgroundColor = .systemGray4
                    bg.addSubview(line)
                }
            }

            let bottomLine = UIView(frame: CGRect(x: 0, y: rowHeight - 0.5, width: totalWidth, height: 0.5))
            bottomLine.backgroundColor = .systemGray5
            bg.addSubview(bottomLine)
        }
    }
}
