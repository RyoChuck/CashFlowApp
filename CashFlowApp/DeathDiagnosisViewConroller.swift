import UIKit

class DeathDiagnosisViewController: UIViewController {

    // MARK: - データ
    var diagnosisExpenses: [String: Double] = [:]
    var diagnosisIncomes: [String: Double] = [:]
    var currentAsset: Double = 0
    var lifeInsurance: Double = 0
    var otherDebt: Double = 0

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

    let incomeCategories = ["給与・月収", "ボーナス", "副業収入", "その他収入"]

    var expenseEvents: [EventItem] = []
    var kids: [Child] = []
    var educationSettings: [EducationSetting] = []

    var educationSection: Int { return categoryGroups.count + 1 }
    var eventSection: Int { return categoryGroups.count + 2 }

    // MARK: - 死亡診断データの保存・読み込み
    static func saveDiagnosisData(expenses: [String: Double], incomes: [String: Double], asset: Double, insurance: Double, debt: Double) {
        if let expData = try? JSONEncoder().encode(expenses) {
            UserDefaults.standard.set(expData, forKey: "diagnosis_expenses")
        }
        if let incData = try? JSONEncoder().encode(incomes) {
            UserDefaults.standard.set(incData, forKey: "diagnosis_incomes")
        }
        UserDefaults.standard.set(asset, forKey: "diagnosis_asset")
        UserDefaults.standard.set(insurance, forKey: "diagnosis_insurance")
        UserDefaults.standard.set(debt, forKey: "diagnosis_debt")
    }

    static func loadDiagnosisData() -> (expenses: [String: Double], incomes: [String: Double], asset: Double, insurance: Double, debt: Double)? {
        guard let expData = UserDefaults.standard.data(forKey: "diagnosis_expenses"),
              let expenses = try? JSONDecoder().decode([String: Double].self, from: expData),
              let incData = UserDefaults.standard.data(forKey: "diagnosis_incomes"),
              let incomes = try? JSONDecoder().decode([String: Double].self, from: incData) else { return nil }
        let asset = UserDefaults.standard.double(forKey: "diagnosis_asset")
        let insurance = UserDefaults.standard.double(forKey: "diagnosis_insurance")
        let debt = UserDefaults.standard.double(forKey: "diagnosis_debt")
        return (expenses, incomes, asset, insurance, debt)
    }

    // MARK: - 遺族年金計算（年額）
    // ・遺族厚生年金 = 老齢厚生年金 × 3/4
    // ・遺族基礎年金 = 795,000 + 子供加算（18歳未満の子がいる場合のみ）
    func calcSurvivorPension(pension: (national: Double, employee: Double, total: Double)) -> Double {
        let survivorEmployee = pension.employee * 0.75

        var survivorNational: Double = 0
        let hasEligibleChild = kids.contains { $0.currentAge < 18 }
        if hasEligibleChild {
            survivorNational = 795_000
            var childCount = 0
            for kid in kids {
                if kid.currentAge < 18 {
                    childCount += 1
                    if childCount <= 2 {
                        survivorNational += 228_700
                    } else {
                        survivorNational += 76_200
                    }
                }
            }
        }

        // 中高齢寡婦加算
        // 条件：夫死亡時点（=現在）で妻が40歳以上65歳未満 かつ 子なし
        // ※夫死亡時点で妻が30歳以上40歳未満の場合は40歳になっても加算されない
        var chukoreikafuKazan: Double = 0
        let spouseSettings = IncomeViewController.loadSpouseSettings()
        let spouseAgeAtDeath = spouseSettings.currentAge  // 現在死亡した場合の妻の年齢
        if !hasEligibleChild && spouseAgeAtDeath >= 40 && spouseAgeAtDeath < 65 {
            chukoreikafuKazan = 612_000
        }

        return survivorEmployee + survivorNational + chukoreikafuKazan
    }

    // 遺族年金を年齢に応じて計算（子供の成長を考慮）
    func calcSurvivorPensionAtAge(age: Int) -> Double {
        let currentAge = IncomeViewController.loadCurrentAge()
        let yearsFromNow = age - currentAge
        let pension = IncomeViewController.estimatedYearlyPension()
        let survivorEmployee = pension.employee * 0.75

        // その年齢時点での子供の年齢を計算
        var survivorNational: Double = 0
        let hasEligibleChild = kids.contains { kid in
            let childAgeAtTime = kid.currentAge + yearsFromNow
            return childAgeAtTime < 18
        }
        if hasEligibleChild {
            survivorNational = 795_000
            var childCount = 0
            for kid in kids {
                let childAgeAtTime = kid.currentAge + yearsFromNow
                if childAgeAtTime < 18 {
                    childCount += 1
                    if childCount <= 2 {
                        survivorNational += 228_700
                    } else {
                        survivorNational += 76_200
                    }
                }
            }
        }

        // 中高齢寡婦加算
        // 夫死亡時点（=現在）の妻の年齢で受給資格を判定
        // ・死亡時点で妻が40歳以上65歳未満 → 65歳まで加算
        // ・死亡時点で妻が30歳以上40歳未満 → 40歳になっても加算されない
        // ・死亡時点で子あり → 子が18歳到達後、妻が40歳以上なら加算開始
        var chukoreikafuKazan: Double = 0
        let spouseSettings = IncomeViewController.loadSpouseSettings()
        let spouseAgeAtDeath = spouseSettings.currentAge  // 現在死亡した場合
        let spouseAgeAtTime = spouseAgeAtDeath + yearsFromNow

        // 死亡時点で子あり（遺族基礎年金受給中）の場合
        let hadEligibleChildAtDeath = kids.contains { $0.currentAge < 18 }
        if hadEligibleChildAtDeath {
            // 子が18歳になった後、かつ死亡時点で配偶者が40歳以上だった場合のみ加算
            if !hasEligibleChild && spouseAgeAtDeath >= 40 && spouseAgeAtTime < 65 {
                chukoreikafuKazan = 612_000
            }
        }else {
            // 死亡時点で子なし
            // 死亡時点で妻が40歳以上の場合のみ、65歳まで加算
            if spouseAgeAtDeath >= 40 && spouseAgeAtTime < 65 {
                chukoreikafuKazan = 612_000
            }
            // 死亡時点で妻が39歳以下の場合は加算なし（40歳になっても対象外）
        }

        return survivorEmployee + survivorNational + chukoreikafuKazan
    }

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

    let graphButton: UIButton = {
        let btn = UIButton(type: .system)
        btn.setTitle("必要保障額グラフを確認", for: .normal)
        btn.titleLabel?.font = UIFont.boldSystemFont(ofSize: 16)
        btn.backgroundColor = .systemBlue
        btn.setTitleColor(.white, for: .normal)
        btn.layer.cornerRadius = 12
        btn.translatesAutoresizingMaskIntoConstraints = false
        return btn
    }()

    let cashFlowButton: UIButton = {
        let btn = UIButton(type: .system)
        btn.setTitle("キャッシュフローを見る", for: .normal)
        btn.titleLabel?.font = UIFont.boldSystemFont(ofSize: 16)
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

        expenseEvents = InputViewController.loadEvents()
        kids = InputViewController.loadChildren()
        educationSettings = InputViewController.loadEducationSettings()

        // 保存済みデータがあればそれを使う、なければデフォルト値を設定
        if let saved = DeathDiagnosisViewController.loadDiagnosisData() {
            diagnosisExpenses = saved.expenses
            diagnosisIncomes = saved.incomes
            currentAsset = saved.asset
            lifeInsurance = saved.insurance
            otherDebt = saved.debt
        } else {
            for group in categoryGroups {
                for item in group.items {
                    diagnosisExpenses[item.name] = InputViewController.loadExpense(category: item.name)
                }
            }
            for event in expenseEvents {
                diagnosisExpenses[event.name] = event.amount
            }
            for cat in incomeCategories {
                diagnosisIncomes[cat] = IncomeViewController.loadIncome(category: cat)
            }
            currentAsset = ForecastViewController.loadCurrentAsset()
        }

        // 遺族年金は毎回最新の設定で再計算（保存データに関わらず）
        let pension = IncomeViewController.estimatedYearlyPension()
        diagnosisIncomes["遺族年金（自動）"] = calcSurvivorPension(pension: pension) / 12

        setupUI()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        DeathDiagnosisViewController.saveDiagnosisData(
            expenses: diagnosisExpenses,
            incomes: diagnosisIncomes,
            asset: currentAsset,
            insurance: lifeInsurance,
            debt: otherDebt
        )
    }

    func setupUI() {
        view.addSubview(segmentControl)
        view.addSubview(tableView)
        view.addSubview(graphButton)
        view.addSubview(cashFlowButton)

        NSLayoutConstraint.activate([
            segmentControl.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            segmentControl.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            segmentControl.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            cashFlowButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
            cashFlowButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            cashFlowButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            cashFlowButton.heightAnchor.constraint(equalToConstant: 52),

            graphButton.bottomAnchor.constraint(equalTo: cashFlowButton.topAnchor, constant: -10),
            graphButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            graphButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            graphButton.heightAnchor.constraint(equalToConstant: 48),

            tableView.topAnchor.constraint(equalTo: segmentControl.bottomAnchor, constant: 12),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: graphButton.topAnchor, constant: -12),
        ])

        segmentControl.addTarget(self, action: #selector(segmentChanged), for: .valueChanged)
        graphButton.addTarget(self, action: #selector(showGraph), for: .touchUpInside)
        cashFlowButton.addTarget(self, action: #selector(showCashFlow), for: .touchUpInside)

        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(DeathExpenseCell.self, forCellReuseIdentifier: "DeathExpenseCell")
        tableView.register(DiagnosisInputCell.self, forCellReuseIdentifier: "DiagnosisInputCell")
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "BasicCell")

        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillShow(_:)), name: UIResponder.keyboardWillShowNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillHide(_:)), name: UIResponder.keyboardWillHideNotification, object: nil)
    }

    @objc func segmentChanged() { tableView.reloadData() }

    @objc func keyboardWillShow(_ notification: Notification) {
        guard let keyboardFrame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
        tableView.contentInset = UIEdgeInsets(top: 0, left: 0, bottom: keyboardFrame.height + 8, right: 0)
    }

    @objc func keyboardWillHide(_ notification: Notification) {
        tableView.contentInset = .zero
    }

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

    func calcRequiredInsurance(atDeathAge deathAge: Int) -> Double {
        let currentAge = IncomeViewController.loadCurrentAge()
        let endAge = 88
        let initialAsset = currentAsset + lifeInsurance - otherDebt
        var asset = initialAsset
        var minAsset = initialAsset

        for i in 0..<max(endAge - deathAge, 1) {
            let age = deathAge + i

            // 遺族年金はその年の子供の年齢で再計算
            let survivorPensionYearly = calcSurvivorPensionAtAge(age: age)
            var yearlyIncome = survivorPensionYearly

            // 遺族年金以外の収入（給与・副業など）も加算
            for cat in incomeCategories {
                yearlyIncome += (diagnosisIncomes[cat] ?? 0) * 12
            }

            let yearlyExpense = totalMonthlyExpense() * 12

            var yearlyEducation: Double = 0
            for kid in kids {
                let yearsFromNow = age - currentAge
                let childAge = kid.currentAge + yearsFromNow
                for stageDef in Child.defaultCosts {
                    if stageDef.ageRange.contains(childAge) {
                        let setting = educationSettings.first(where: { $0.childId == kid.id && $0.stage == stageDef.stage })
                        let isPrivate = setting?.isPrivate ?? false
                        yearlyEducation += isPrivate ? stageDef.privateCost : stageDef.publicCost
                    }
                }
            }

            var eventExpense: Double = 0
            for event in expenseEvents {
                let start = event.startAge > 0 ? event.startAge : deathAge
                let amount = diagnosisExpenses[event.name] ?? event.amount
                if age >= start && event.years > 0 && (age - start) % event.years == 0 {
                    eventExpense += amount
                }
            }

            let balance = yearlyIncome - yearlyExpense - yearlyEducation - eventExpense
            asset += balance
            minAsset = min(minAsset, asset)
        }

        return max(0, -minAsset)
    }

    @objc func showGraph() {
        let vc = InsuranceGraphViewController()
        vc.calcRequiredInsurance = calcRequiredInsurance
        navigationController?.pushViewController(vc, animated: true)
    }

    @objc func showCashFlow() {
        let vc = DeathCashFlowViewController()
        vc.currentAsset = currentAsset + lifeInsurance - otherDebt
        vc.monthlyExpense = totalMonthlyExpense()
        vc.expenseEvents = expenseEvents
        vc.diagnosisExpenses = diagnosisExpenses
        vc.kids = kids
        vc.educationSettings = educationSettings
        vc.diagnosisIncomes = diagnosisIncomes
        vc.calcSurvivorPensionAtAge = calcSurvivorPensionAtAge
        navigationController?.pushViewController(vc, animated: true)
    }
}

// MARK: - TableView
extension DeathDiagnosisViewController: UITableViewDelegate, UITableViewDataSource {

    func numberOfSections(in tableView: UITableView) -> Int {
        if segmentControl.selectedSegmentIndex == 0 {
            return 1 + categoryGroups.count + 1 + (expenseEvents.isEmpty ? 0 : 1)
        } else {
            return 2
        }
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        if segmentControl.selectedSegmentIndex == 0 {
            if section == 0 { return "初期資産・負債" }
            let groupIndex = section - 1
            if groupIndex < categoryGroups.count { return categoryGroups[groupIndex].title }
            if section == educationSection { return "教育費" }
            return "イベント関連支出"
        } else {
            return section == 0 ? "遺族年金（自動計算）" : "遺族の月収入"
        }
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        if segmentControl.selectedSegmentIndex == 0 {
            if section == 0 { return 3 }
            let groupIndex = section - 1
            if groupIndex < categoryGroups.count { return categoryGroups[groupIndex].items.count }
            if section == educationSection {
                if kids.isEmpty { return 1 }
                return kids.reduce(0) { count, kid in
                    count + Child.defaultCosts.filter { $0.ageRange.upperBound >= kid.currentAge }.count + 1
                }
            }
            return expenseEvents.count
        } else {
            return section == 0 ? 1 : incomeCategories.count
        }
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {

        if segmentControl.selectedSegmentIndex == 0 {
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

            if indexPath.section == educationSection {
                if kids.isEmpty {
                    let cell = tableView.dequeueReusableCell(withIdentifier: "BasicCell", for: indexPath)
                    var config = cell.defaultContentConfiguration()
                    config.text = "子供が登録されていません"
                    config.textProperties.color = .secondaryLabel
                    config.textProperties.alignment = .center
                    cell.contentConfiguration = config
                    cell.selectionStyle = .none
                    return cell
                }

                var rowCounter = 0
                for kid in kids {
                    if indexPath.row == rowCounter {
                        let cell = UITableViewCell(style: .value1, reuseIdentifier: nil)
                        cell.textLabel?.text = "👶 \(kid.name)（現在\(kid.currentAge)歳）"
                        cell.textLabel?.font = UIFont.boldSystemFont(ofSize: 15)
                        cell.selectionStyle = .none
                        cell.backgroundColor = .secondarySystemGroupedBackground
                        return cell
                    }
                    rowCounter += 1

                    let futureStages = Child.defaultCosts.filter { $0.ageRange.upperBound >= kid.currentAge }
                    for stageDef in futureStages {
                        if indexPath.row == rowCounter {
                            let setting = educationSettings.first(where: { $0.childId == kid.id && $0.stage == stageDef.stage })
                            let isPrivate = setting?.isPrivate ?? false
                            let yearlyAmount = isPrivate ? stageDef.privateCost : stageDef.publicCost
                            let monthlyAmount = yearlyAmount / 12
                            let isCurrent = stageDef.ageRange.contains(kid.currentAge)

                            let cell = UITableViewCell(style: .value1, reuseIdentifier: nil)
                            cell.textLabel?.text = (isCurrent ? "▶ " : "") + stageDef.stage
                            cell.textLabel?.font = isCurrent ? UIFont.boldSystemFont(ofSize: 14) : UIFont.systemFont(ofSize: 14)
                            cell.textLabel?.textColor = isCurrent ? .label : .secondaryLabel
                            cell.detailTextLabel?.text = "¥\(Int(monthlyAmount).formatted())円/月（\(isPrivate ? "私立" : "公立")）"
                            cell.detailTextLabel?.font = UIFont.systemFont(ofSize: 12)
                            cell.detailTextLabel?.textColor = .systemPurple
                            cell.selectionStyle = .none
                            return cell
                        }
                        rowCounter += 1
                    }
                }
            }

            if indexPath.section == eventSection && !expenseEvents.isEmpty {
                let event = expenseEvents[indexPath.row]
                let cell = tableView.dequeueReusableCell(withIdentifier: "DiagnosisInputCell", for: indexPath) as! DiagnosisInputCell
                cell.configure(title: event.name, unit: "円/回", value: diagnosisExpenses[event.name] ?? event.amount)
                cell.onValueChanged = { [weak self] val in self?.diagnosisExpenses[event.name] = val }
                return cell
            }

        } else {
            if indexPath.section == 0 {
                let cell = tableView.dequeueReusableCell(withIdentifier: "BasicCell", for: indexPath)
                let pension = IncomeViewController.estimatedYearlyPension()
                let yearlySurvivor = calcSurvivorPension(pension: pension)
                let monthlySurvivor = yearlySurvivor / 12
                let hasChild = kids.contains { $0.currentAge < 18 }
                cell.textLabel?.text = hasChild ? "遺族年金（厚生3/4＋基礎）" : "遺族年金（厚生3/4）"
                cell.detailTextLabel?.text = "¥\(Int(monthlySurvivor).formatted())円/月"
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

        return UITableViewCell()
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat { return 60 }
}

// MARK: - 必要保障額グラフ画面
class InsuranceGraphViewController: UIViewController {

    var calcRequiredInsurance: ((Int) -> Double)?

    let scrollView: UIScrollView = {
        let sv = UIScrollView()
        sv.translatesAutoresizingMaskIntoConstraints = false
        sv.showsHorizontalScrollIndicator = true
        return sv
    }()

    let yAxisView: InsuranceYAxisView = {
        let v = InsuranceYAxisView()
        v.translatesAutoresizingMaskIntoConstraints = false
        v.backgroundColor = .systemBackground
        return v
    }()

    let graphView: InsuranceGraphView = {
        let v = InsuranceGraphView()
        return v
    }()

    let summaryLabel: UILabel = {
        let label = UILabel()
        label.textAlignment = .center
        label.font = UIFont.boldSystemFont(ofSize: 14)
        label.numberOfLines = 2
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    let yAxisWidth: CGFloat = 60

    override func viewDidLoad() {
        super.viewDidLoad()
        setOrangeTitleView("必要保障額グラフ")
        view.backgroundColor = .systemBackground

        view.addSubview(summaryLabel)
        view.addSubview(yAxisView)
        view.addSubview(scrollView)
        scrollView.addSubview(graphView)

        NSLayoutConstraint.activate([
            summaryLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            summaryLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            summaryLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            yAxisView.topAnchor.constraint(equalTo: summaryLabel.bottomAnchor, constant: 8),
            yAxisView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            yAxisView.widthAnchor.constraint(equalToConstant: yAxisWidth),
            yAxisView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),

            scrollView.topAnchor.constraint(equalTo: summaryLabel.bottomAnchor, constant: 8),
            scrollView.leadingAnchor.constraint(equalTo: yAxisView.trailingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
        ])
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        buildGraph()
    }

    func buildGraph() {
        guard let calc = calcRequiredInsurance else { return }

        let currentAge = IncomeViewController.loadCurrentAge()
        let endAge = 88
        let years = max(endAge - currentAge, 1)

        var insuranceData: [Double] = []
        var labels: [String] = []

        for i in 0..<years {
            let age = currentAge + i
            labels.append("\(age)歳")
            insuranceData.append(calc(age))
        }

        let maxValue = (insuranceData.max() ?? 1) * 1.1
        let currentRequired = insuranceData.first ?? 0

        if currentRequired > 0 {
            summaryLabel.text = "現時点の必要保障額：¥\(Int(currentRequired / 10000))万円\n年齢とともに逓減していきます"
            summaryLabel.textColor = .systemRed
        } else {
            summaryLabel.text = "現時点では保障は不要です✅\n遺族の収支がプラスのため"
            summaryLabel.textColor = .systemGreen
        }

        let availableWidth = scrollView.bounds.width
        guard availableWidth > 0 else { return }

        let barWidth: CGFloat = max(8, (availableWidth - 8) / CGFloat(years) - 4)
        let spacing: CGFloat = 4
        let graphWidth = CGFloat(years) * (barWidth + spacing) + 8
        let graphHeight: CGFloat = scrollView.bounds.height > 0 ? scrollView.bounds.height : 400
        let totalWidth = max(graphWidth, availableWidth)

        yAxisView.maxValue = maxValue
        yAxisView.graphHeight = graphHeight
        yAxisView.setNeedsDisplay()

        graphView.frame = CGRect(x: 0, y: 0, width: totalWidth, height: graphHeight)
        scrollView.contentSize = CGSize(width: totalWidth, height: graphHeight)

        graphView.insuranceData = insuranceData
        graphView.labels = labels
        graphView.barWidth = barWidth
        graphView.spacing = spacing
        graphView.maxValue = maxValue
        graphView.setNeedsDisplay()
    }
}

// MARK: - InsuranceYAxisView
class InsuranceYAxisView: UIView {

    var maxValue: Double = 1
    var graphHeight: CGFloat = 400

    override func draw(_ rect: CGRect) {
        UIColor.systemBackground.setFill()
        UIBezierPath(rect: rect).fill()

        let topPadding: CGFloat = 20
        let bottomPadding: CGFloat = 30
        let drawHeight = graphHeight - topPadding - bottomPadding

        let ySteps = 4
        for i in 0...ySteps {
            let ratio = Double(i) / Double(ySteps)
            let value = maxValue * (1.0 - ratio)
            let y = topPadding + drawHeight * CGFloat(ratio)

            let labelText = "¥\(Int(value / 10000))万"
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 9),
                .foregroundColor: UIColor.secondaryLabel
            ]
            let size = (labelText as NSString).size(withAttributes: attrs)
            (labelText as NSString).draw(
                at: CGPoint(x: rect.width - size.width - 2, y: y - 6),
                withAttributes: attrs
            )
        }
    }
}

// MARK: - InsuranceGraphView
class InsuranceGraphView: UIView {

    var insuranceData: [Double] = []
    var labels: [String] = []
    var barWidth: CGFloat = 16
    var spacing: CGFloat = 4
    var maxValue: Double = 1

    override func draw(_ rect: CGRect) {
        guard !insuranceData.isEmpty else { return }

        UIColor.systemBackground.setFill()
        UIBezierPath(rect: rect).fill()

        let topPadding: CGFloat = 20
        let bottomPadding: CGFloat = 30
        let graphHeight = rect.height - topPadding - bottomPadding

        let ySteps = 4
        for i in 0...ySteps {
            let y = topPadding + graphHeight * CGFloat(i) / CGFloat(ySteps)
            let gridPath = UIBezierPath()
            UIColor.systemGray5.setStroke()
            gridPath.lineWidth = 0.5
            gridPath.move(to: CGPoint(x: 0, y: y))
            gridPath.addLine(to: CGPoint(x: rect.width, y: y))
            gridPath.stroke()
        }

        for (i, value) in insuranceData.enumerated() {
            let x = CGFloat(i) * (barWidth + spacing)
            let barH = CGFloat(value / maxValue) * graphHeight
            let barY = topPadding + graphHeight - barH
            let barRect = CGRect(x: x, y: barY, width: barWidth, height: barH)

            let ratio = value / maxValue
            let color: UIColor
            if ratio > 0.6 {
                color = UIColor.systemRed.withAlphaComponent(0.7)
            } else if ratio > 0.3 {
                color = UIColor.systemOrange.withAlphaComponent(0.7)
            } else if value > 0 {
                color = UIColor.systemYellow.withAlphaComponent(0.7)
            } else {
                color = UIColor.systemGreen.withAlphaComponent(0.7)
            }
            color.setFill()
            UIBezierPath(roundedRect: barRect, cornerRadius: 1).fill()
        }

        let linePath = UIBezierPath()
        linePath.lineWidth = 2
        UIColor.systemRed.setStroke()

        for (i, value) in insuranceData.enumerated() {
            let x = CGFloat(i) * (barWidth + spacing) + barWidth / 2
            let y = topPadding + graphHeight - CGFloat(value / maxValue) * graphHeight
            if i == 0 { linePath.move(to: CGPoint(x: x, y: y)) }
            else { linePath.addLine(to: CGPoint(x: x, y: y)) }
            UIColor.systemRed.setFill()
            UIBezierPath(arcCenter: CGPoint(x: x, y: y), radius: 2.5, startAngle: 0, endAngle: .pi*2, clockwise: true).fill()
        }
        linePath.stroke()

        for (i, label) in labels.enumerated() {
            guard i % 5 == 0 else { continue }
            let x = CGFloat(i) * (barWidth + spacing)
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 9),
                .foregroundColor: UIColor.label
            ]
            let labelSize = (label as NSString).size(withAttributes: attrs)
            let centerX = x + barWidth / 2
            (label as NSString).draw(
                at: CGPoint(x: centerX - labelSize.width / 2, y: topPadding + graphHeight + 4),
                withAttributes: attrs
            )
        }
    }
}

// MARK: - DeathExpenseCell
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
        let education: Double
        let eventExpense: Double
        let balance: Double
        let totalAsset: Double
    }

    var currentAsset: Double = 0
    var monthlyExpense: Double = 0
    var expenseEvents: [EventItem] = []
    var diagnosisExpenses: [String: Double] = [:]
    var diagnosisIncomes: [String: Double] = [:]
    var kids: [Child] = []
    var educationSettings: [EducationSetting] = []
    var calcSurvivorPensionAtAge: ((Int) -> Double)?

    let incomeCategories = ["給与・月収", "ボーナス", "副業収入", "その他収入"]

    var rows: [CashFlowRow] = []
    let columns = ["年齢", "収入", "支出", "教育費", "イベント", "収支", "累計資産"]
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

            // 遺族年金はその年齢での子供の状況で再計算
            let survivorPensionYearly = calcSurvivorPensionAtAge?(age) ?? 0
            var yearlyIncome = survivorPensionYearly
            // 遺族年金以外の収入も加算
            for cat in incomeCategories {
                yearlyIncome += (diagnosisIncomes[cat] ?? 0) * 12
            }

            let yearlyExpense = monthlyExpense * 12

            var yearlyEducation: Double = 0
            for kid in kids {
                let yearsFromNow = age - currentAge
                let childAge = kid.currentAge + yearsFromNow
                for stageDef in Child.defaultCosts {
                    if stageDef.ageRange.contains(childAge) {
                        let setting = educationSettings.first(where: { $0.childId == kid.id && $0.stage == stageDef.stage })
                        let isPrivate = setting?.isPrivate ?? false
                        yearlyEducation += isPrivate ? stageDef.privateCost : stageDef.publicCost
                    }
                }
            }

            var eventExpense: Double = 0
            for event in expenseEvents {
                let start = event.startAge > 0 ? event.startAge : currentAge
                let amount = diagnosisExpenses[event.name] ?? event.amount
                if age >= start && event.years > 0 && (age - start) % event.years == 0 {
                    eventExpense += amount
                }
            }

            let balance = yearlyIncome - yearlyExpense - yearlyEducation - eventExpense
            asset += balance

            rows.append(CashFlowRow(
                age: age, income: yearlyIncome, expense: yearlyExpense,
                education: yearlyEducation, eventExpense: eventExpense,
                balance: balance, totalAsset: asset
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
            label.font = UIFont.boldSystemFont(ofSize: 10)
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
                row.education > 0 ? "¥\(Int(row.education / 10000))万" : "-",
                row.eventExpense > 0 ? "¥\(Int(row.eventExpense / 10000))万" : "-",
                "¥\(Int(row.balance / 10000))万",
                "¥\(Int(row.totalAsset / 10000))万",
            ]

            for (colIdx, val) in values.enumerated() {
                let label = UILabel(frame: CGRect(x: CGFloat(colIdx) * colWidth + 2, y: 0, width: colWidth - 4, height: rowHeight))
                label.text = val
                label.font = colIdx == 0 ? UIFont.boldSystemFont(ofSize: 10) : UIFont.systemFont(ofSize: 10)
                label.textAlignment = colIdx == 0 ? .center : .right
                label.adjustsFontSizeToFitWidth = true
                label.minimumScaleFactor = 0.7
                if colIdx == 5 { label.textColor = row.balance >= 0 ? .systemBlue : .systemRed }
                else if colIdx == 6 { label.textColor = row.totalAsset >= 0 ? .label : .systemRed }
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
