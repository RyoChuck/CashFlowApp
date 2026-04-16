
import UIKit

// MARK: - モデル
struct IncomeCategory {
    let name: String
    let isBonus: Bool

    init(name: String, isBonus: Bool = false) {
        self.name = name
        self.isBonus = isBonus
    }

    var monthlyAmount: Double {
        let amount = IncomeViewController.loadIncome(category: name)
        if isBonus {
            let times = IncomeViewController.loadBonusTimes()
            return (amount * Double(times)) / 12.0
        }
        return amount
    }
}

struct IncomeEvent: Codable {
    let id: String
    let name: String
    let type: IncomeEventType
    let age: Int
    let endAge: Int
    let amount: Double

    enum IncomeEventType: String, Codable {
        case lumpSum
        case recurring
    }
}

struct AgeIncome: Codable {
    let id: String
    let age: Int
    let yearlyAmount: Double        // 手取り年収
    var grossYearlyAmount: Double   // ✅ 額面年収（任意・年金計算に使用）

    init(id: String, age: Int, yearlyAmount: Double, grossYearlyAmount: Double = 0) {
        self.id = id
        self.age = age
        self.yearlyAmount = yearlyAmount
        self.grossYearlyAmount = grossYearlyAmount
    }
}

struct PensionSettings: Codable {
    var startWorkAge: Int
    var pensionStartAge: Int
    var employeeYears: Int
    var nationalOnlyYears: Int

    static let defaultValue = PensionSettings(
        startWorkAge: 22,
        pensionStartAge: 65,
        employeeYears: 40,
        nationalOnlyYears: 0
    )
}

struct SpouseSettings: Codable {
    var currentAge: Int
    var monthlyIncome: Double
    var bonusAmount: Double
    var bonusTimes: Int
    var workEndAge: Int
    var employeeYears: Int
    var nationalOnlyYears: Int
    var pensionStartAge: Int

    static let defaultValue = SpouseSettings(
        currentAge: 30,
        monthlyIncome: 0,
        bonusAmount: 0,
        bonusTimes: 2,
        workEndAge: 60,
        employeeYears: 30,
        nationalOnlyYears: 0,
        pensionStartAge: 65
    )
}

class IncomeViewController: UIViewController {

    let incomeCategories: [IncomeCategory] = [
        IncomeCategory(name: "給与・月収"),
        IncomeCategory(name: "ボーナス", isBonus: true),
        IncomeCategory(name: "副業収入"),
        IncomeCategory(name: "その他収入"),
    ]

    var incomeEvents: [IncomeEvent] = []
    var ageIncomes: [AgeIncome] = []
    var pensionSettings: PensionSettings = PensionSettings.defaultValue
    var spouseSettings: SpouseSettings = SpouseSettings.defaultValue

    // MARK: - データ保存
    static func saveIncome(category: String, amount: Double) {
        UserDefaults.standard.set(amount, forKey: "income_\(category)")
    }

    static func loadIncome(category: String) -> Double {
        return UserDefaults.standard.double(forKey: "income_\(category)")
    }

    static func saveBonusTimes(_ times: Int) {
        UserDefaults.standard.set(times, forKey: "bonus_times")
    }

    static func loadBonusTimes() -> Int {
        let val = UserDefaults.standard.integer(forKey: "bonus_times")
        return val > 0 ? val : 2
    }

    static func saveCurrentAge(_ age: Int) {
        UserDefaults.standard.set(age, forKey: "current_age")
    }

    static func loadCurrentAge() -> Int {
        let val = UserDefaults.standard.integer(forKey: "current_age")
        return val > 0 ? val : 30
    }

    // ✅ 額面年収（基本収入用）
    static func saveGrossYearlyIncome(_ amount: Double) {
        UserDefaults.standard.set(amount, forKey: "gross_yearly_income")
    }

    static func loadGrossYearlyIncome() -> Double {
        return UserDefaults.standard.double(forKey: "gross_yearly_income")
    }

    static func saveIncomeEvents(_ events: [IncomeEvent]) {
        if let data = try? JSONEncoder().encode(events) {
            UserDefaults.standard.set(data, forKey: "income_events")
        }
    }

    static func loadIncomeEvents() -> [IncomeEvent] {
        guard let data = UserDefaults.standard.data(forKey: "income_events"),
              let events = try? JSONDecoder().decode([IncomeEvent].self, from: data) else { return [] }
        return events
    }

    static func saveAgeIncomes(_ items: [AgeIncome]) {
        if let data = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(data, forKey: "age_incomes")
        }
    }

    static func loadAgeIncomes() -> [AgeIncome] {
        guard let data = UserDefaults.standard.data(forKey: "age_incomes"),
              let items = try? JSONDecoder().decode([AgeIncome].self, from: data) else { return [] }
        return items.sorted { $0.age < $1.age }
    }

    static func savePensionSettings(_ settings: PensionSettings) {
        if let data = try? JSONEncoder().encode(settings) {
            UserDefaults.standard.set(data, forKey: "pension_settings")
        }
    }

    static func loadPensionSettings() -> PensionSettings {
        guard let data = UserDefaults.standard.data(forKey: "pension_settings"),
              let settings = try? JSONDecoder().decode(PensionSettings.self, from: data) else {
            return PensionSettings.defaultValue
        }
        return settings
    }

    static func saveSpouseSettings(_ settings: SpouseSettings) {
        if let data = try? JSONEncoder().encode(settings) {
            UserDefaults.standard.set(data, forKey: "spouse_settings")
        }
    }

    static func loadSpouseSettings() -> SpouseSettings {
        guard let data = UserDefaults.standard.data(forKey: "spouse_settings"),
              let settings = try? JSONDecoder().decode(SpouseSettings.self, from: data) else {
            return SpouseSettings.defaultValue
        }
        return settings
    }

    // MARK: - 年金計算（本人）
    static func estimatedYearlyPension() -> (national: Double, employee: Double, total: Double) {
        let settings = loadPensionSettings()

        // 国民年金（老齢基礎年金）
        let totalNationalMonths = (settings.employeeYears + settings.nationalOnlyYears) * 12
        let nationalYearly = 795_000.0 * Double(min(totalNationalMonths, 480)) / 480.0

        // ✅ 標準報酬月額：額面年収が入力されていればそちらを優先
        let standardMonthlyRemuneration: Double
        let grossYearly = loadGrossYearlyIncome()
        if grossYearly > 0 {
            standardMonthlyRemuneration = grossYearly / 12.0
        } else {
            let monthlySalary = loadIncome(category: "給与・月収")
            let bonusAmount = loadIncome(category: "ボーナス")
            let bonusTimes = Double(loadBonusTimes())
            let avgMonthlyBonus = (bonusAmount * bonusTimes) / 12.0
            standardMonthlyRemuneration = monthlySalary + avgMonthlyBonus
        }

        // 厚生年金 = 平均標準報酬月額 × 5.481/1000 × 加入月数
        let employeeMonths = settings.employeeYears * 12
        let employeeYearly = standardMonthlyRemuneration * 0.005481 * Double(employeeMonths)

        return (nationalYearly, employeeYearly, nationalYearly + employeeYearly)
    }

    // MARK: - 年金計算（配偶者）
    static func estimatedSpousePension() -> (national: Double, employee: Double, total: Double) {
        let spouse = loadSpouseSettings()
        let totalNationalMonths = (spouse.employeeYears + spouse.nationalOnlyYears) * 12
        let nationalYearly = 795_000.0 * Double(min(totalNationalMonths, 480)) / 480.0
        let avgMonthlyIncome = spouse.monthlyIncome
        let employeeMonths = spouse.employeeYears * 12
        let employeeYearly = avgMonthlyIncome * 0.005481 * Double(employeeMonths)
        return (nationalYearly, employeeYearly, nationalYearly + employeeYearly)
    }

    // MARK: - 年収計算（本人＋配偶者）
    static func yearlyIncomeAt(age: Int) -> Double {
        let ageIncomes = loadAgeIncomes()
        let baseYearly = totalMonthlyIncome() * 12
        let mySettings = loadPensionSettings()
        let spouse = loadSpouseSettings()
        let myCurrentAge = loadCurrentAge()

        var income: Double
        if ageIncomes.isEmpty {
            income = baseYearly
        } else {
            let applicable = ageIncomes.filter { $0.age <= age }.sorted { $0.age > $1.age }
            income = applicable.first?.yearlyAmount ?? baseYearly
        }

        if age >= mySettings.pensionStartAge {
            income += estimatedYearlyPension().total
        }

        let spouseAge = spouse.currentAge + (age - myCurrentAge)

        if spouseAge < spouse.workEndAge && spouse.monthlyIncome > 0 {
            let spouseBonus = spouse.bonusAmount * Double(spouse.bonusTimes)
            income += spouse.monthlyIncome * 12 + spouseBonus
        }

        if spouseAge >= spouse.pensionStartAge {
            income += estimatedSpousePension().total
        }

        return income
    }

    static func totalMonthlyIncome() -> Double {
        let categories: [IncomeCategory] = [
            IncomeCategory(name: "給与・月収"),
            IncomeCategory(name: "ボーナス", isBonus: true),
            IncomeCategory(name: "副業収入"),
            IncomeCategory(name: "その他収入"),
        ]
        return categories.reduce(0) { $0 + $1.monthlyAmount }
    }

    // MARK: - UI
    let tableView: UITableView = {
        let tv = UITableView(frame: .zero, style: .insetGrouped)
        tv.translatesAutoresizingMaskIntoConstraints = false
        return tv
    }()

    let totalLabel: UILabel = {
        let label = UILabel()
        label.textAlignment = .center
        label.font = UIFont.boldSystemFont(ofSize: 19)
        label.textColor = .systemBlue
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    // ✅ 基本収入セクション: カテゴリ4行 + 手取り年収 + 額面年収 = 6行
    var section1RowCount: Int { return incomeCategories.count + 2 }

    // MARK: - ライフサイクル
    override func viewDidLoad() {
        super.viewDidLoad()
        setOrangeTitleView("収入入力")
        applySpringBackground()

        view.addSubview(totalLabel)
        view.addSubview(tableView)
        tableView.backgroundColor = .clear

        NSLayoutConstraint.activate([
            totalLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            totalLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            totalLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            tableView.topAnchor.constraint(equalTo: totalLabel.bottomAnchor, constant: 8),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(IncomeCell.self, forCellReuseIdentifier: "IncomeCell")
        tableView.register(IncomeEventCell.self, forCellReuseIdentifier: "IncomeEventCell")
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "AddCell")
        tableView.register(CurrentIncomeCell.self, forCellReuseIdentifier: "CurrentIncomeCell")
        tableView.register(GrossIncomeCell.self, forCellReuseIdentifier: "GrossIncomeCell")  // ✅

        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillShow(_:)), name: UIResponder.keyboardWillShowNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillHide(_:)), name: UIResponder.keyboardWillHideNotification, object: nil)

        incomeEvents = IncomeViewController.loadIncomeEvents()
        ageIncomes = IncomeViewController.loadAgeIncomes()
        pensionSettings = IncomeViewController.loadPensionSettings()
        spouseSettings = IncomeViewController.loadSpouseSettings()
        updateTotals()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        incomeEvents = IncomeViewController.loadIncomeEvents()
        ageIncomes = IncomeViewController.loadAgeIncomes()
        pensionSettings = IncomeViewController.loadPensionSettings()
        spouseSettings = IncomeViewController.loadSpouseSettings()
        tableView.reloadData()
        updateTotals()
    }

    func updateTotals() {
        let income = IncomeViewController.totalMonthlyIncome()
        totalLabel.text = "月平均収入合計：¥\(Int(income).formatted())"
    }

    // MARK: - ⓘアクセサリーヘルパー
    func makeInfoAccessory(tipKey: String, for cell: UITableViewCell) -> UIView {
        let container = UIView(frame: CGRect(x: 0, y: 0, width: 52, height: 44))

        if !tipKey.isEmpty, let tip = TipsData.tip(for: tipKey) {
            let infoBtn = UIButton(type: .system)
            infoBtn.setTitle("ⓘ", for: .normal)
            infoBtn.titleLabel?.font = UIFont.systemFont(ofSize: 14)
            infoBtn.setTitleColor(.systemBlue, for: .normal)
            infoBtn.frame = CGRect(x: 0, y: 0, width: 28, height: 44)
            let handler = InfoTapHandler(action: { [weak self] in
                guard let self = self else { return }
                let alert = UIAlertController(title: "ⓘ \(tipKey)", message: tip.info, preferredStyle: .alert)
                alert.addAction(UIAlertAction(title: "OK", style: .default))
                self.present(alert, animated: true)
            })
            infoBtn.addTarget(handler, action: #selector(InfoTapHandler.tapped), for: .touchUpInside)
            objc_setAssociatedObject(infoBtn, &InfoTapHandler.key, handler, .OBJC_ASSOCIATION_RETAIN)
            container.addSubview(infoBtn)
        }

        let chevron = UIImageView(image: UIImage(systemName: "chevron.right"))
        chevron.tintColor = .systemGray3
        chevron.frame = CGRect(x: 30, y: 14, width: 14, height: 16)
        chevron.contentMode = .scaleAspectFit
        container.addSubview(chevron)

        return container
    }

    // MARK: - アラート共通
    func showAgeAlert() {
        let alert = UIAlertController(title: "現在の年齢", message: nil, preferredStyle: .alert)
        alert.addTextField { tf in
            tf.keyboardType = .numberPad
            tf.text = "\(IncomeViewController.loadCurrentAge())"
        }
        alert.addAction(UIAlertAction(title: "キャンセル", style: .cancel))
        alert.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
            if let text = alert.textFields?.first?.text, let age = Int(text), age > 0 {
                IncomeViewController.saveCurrentAge(age)
                self?.tableView.reloadData()
            }
        })
        present(alert, animated: true)
    }

    func showBonusTimesAlert() {
        let alert = UIAlertController(title: "ボーナスは年何回？", message: nil, preferredStyle: .alert)
        alert.addTextField { tf in
            tf.keyboardType = .numberPad
            tf.text = "\(IncomeViewController.loadBonusTimes())"
        }
        alert.addAction(UIAlertAction(title: "キャンセル", style: .cancel))
        alert.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
            if let text = alert.textFields?.first?.text, let times = Int(text), times > 0 {
                IncomeViewController.saveBonusTimes(times)
                self?.tableView.reloadData()
                self?.updateTotals()
            }
        })
        present(alert, animated: true)
    }

    // ✅ 年齢別年収アラート：手取り＋額面の両方を入力
    func showAgeIncomeAlert(editing item: AgeIncome? = nil) {
        let fmt = NumberFormatter()
        fmt.numberStyle = .decimal
        let alert = UIAlertController(title: "年齢別年収", message: "年齢・手取り年収・額面年収を入力してください", preferredStyle: .alert)
        alert.addTextField { tf in
            tf.placeholder = "年齢（例：40）"
            tf.keyboardType = .numberPad
            tf.text = item != nil ? "\(item!.age)" : ""
        }
        alert.addTextField { tf in
            tf.placeholder = "手取り年収（例：5,000,000）"
            tf.keyboardType = .decimalPad
            tf.text = item != nil ? (fmt.string(from: NSNumber(value: Int(item!.yearlyAmount))) ?? "\(Int(item!.yearlyAmount))") : ""
        }
        alert.addTextField { tf in
            tf.placeholder = "額面年収（例：6,000,000）"
            tf.keyboardType = .decimalPad
            tf.text = item != nil && item!.grossYearlyAmount > 0 ? (fmt.string(from: NSNumber(value: Int(item!.grossYearlyAmount))) ?? "\(Int(item!.grossYearlyAmount))") : ""
        }
        alert.addAction(UIAlertAction(title: "キャンセル", style: .cancel))
        alert.addAction(UIAlertAction(title: item != nil ? "更新" : "追加", style: .default) { [weak self] _ in
            guard let self = self,
                  let ageText = alert.textFields?[0].text, let age = Int(ageText),
                  let amountText = alert.textFields?[1].text,
                  let amount = Double(amountText.replacingOccurrences(of: ",", with: "")) else { return }
            let grossAmount = Double((alert.textFields?[2].text ?? "").replacingOccurrences(of: ",", with: "")) ?? 0
            var updated = IncomeViewController.loadAgeIncomes()
            let newItem = AgeIncome(
                id: item?.id ?? UUID().uuidString,
                age: age,
                yearlyAmount: amount,
                grossYearlyAmount: grossAmount
            )
            if let item = item, let idx = updated.firstIndex(where: { $0.id == item.id }) {
                updated[idx] = newItem
            } else {
                updated.append(newItem)
            }
            updated.sort { $0.age < $1.age }
            IncomeViewController.saveAgeIncomes(updated)
            self.ageIncomes = updated
            self.tableView.reloadData()
        })
        present(alert, animated: true)
    }

    func showPensionSettingAlert(field: String) {
        let titles: [String: String] = [
            "startWorkAge": "就労開始年齢",
            "pensionStartAge": "受給開始年齢",
            "employeeYears": "厚生年金加入予定年数",
            "nationalOnlyYears": "国民年金のみ加入年数"
        ]
        let current: String
        switch field {
        case "startWorkAge":      current = "\(pensionSettings.startWorkAge)"
        case "pensionStartAge":   current = "\(pensionSettings.pensionStartAge)"
        case "employeeYears":     current = "\(pensionSettings.employeeYears)"
        case "nationalOnlyYears": current = "\(pensionSettings.nationalOnlyYears)"
        default: return
        }
        let alert = UIAlertController(title: titles[field], message: nil, preferredStyle: .alert)
        alert.addTextField { tf in
            tf.keyboardType = .numberPad
            tf.text = current
        }
        alert.addAction(UIAlertAction(title: "キャンセル", style: .cancel))
        alert.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
            guard let self = self,
                  let text = alert.textFields?.first?.text,
                  let val = Int(text), val >= 0 else { return }
            switch field {
            case "startWorkAge":      self.pensionSettings.startWorkAge = val
            case "pensionStartAge":   self.pensionSettings.pensionStartAge = val
            case "employeeYears":     self.pensionSettings.employeeYears = val
            case "nationalOnlyYears": self.pensionSettings.nationalOnlyYears = val
            default: break
            }
            IncomeViewController.savePensionSettings(self.pensionSettings)
            self.tableView.reloadData()
        })
        present(alert, animated: true)
    }

    // MARK: - 配偶者アラート
    func showSpouseAlert(field: String) {
        let titles: [String: String] = [
            "currentAge":       "配偶者の現在年齢",
            "monthlyIncome":    "配偶者の給与（月収）",
            "bonusAmount":      "配偶者のボーナス（1回あたり）",
            "bonusTimes":       "配偶者のボーナス回数（年）",
            "workEndAge":       "配偶者の就労終了予定年齢",
            "employeeYears":    "配偶者の厚生年金加入予定年数",
            "nationalOnlyYears":"配偶者の国民年金のみ加入年数",
            "pensionStartAge":  "配偶者の年金受給開始年齢"
        ]
        let current: String
        switch field {
        case "currentAge":        current = "\(spouseSettings.currentAge)"
        case "monthlyIncome":     current = "\(Int(spouseSettings.monthlyIncome))"
        case "bonusAmount":       current = "\(Int(spouseSettings.bonusAmount))"
        case "bonusTimes":        current = "\(spouseSettings.bonusTimes)"
        case "workEndAge":        current = "\(spouseSettings.workEndAge)"
        case "employeeYears":     current = "\(spouseSettings.employeeYears)"
        case "nationalOnlyYears": current = "\(spouseSettings.nationalOnlyYears)"
        case "pensionStartAge":   current = "\(spouseSettings.pensionStartAge)"
        default: return
        }
        let alert = UIAlertController(title: titles[field], message: nil, preferredStyle: .alert)
        alert.addTextField { tf in
            tf.keyboardType = .decimalPad
            tf.text = current
        }
        alert.addAction(UIAlertAction(title: "キャンセル", style: .cancel))
        alert.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
            guard let self = self,
                  let text = alert.textFields?.first?.text else { return }
            switch field {
            case "currentAge":        self.spouseSettings.currentAge = Int(text) ?? 30
            case "monthlyIncome":     self.spouseSettings.monthlyIncome = Double(text) ?? 0
            case "bonusAmount":       self.spouseSettings.bonusAmount = Double(text) ?? 0
            case "bonusTimes":        self.spouseSettings.bonusTimes = Int(text) ?? 2
            case "workEndAge":        self.spouseSettings.workEndAge = Int(text) ?? 60
            case "employeeYears":     self.spouseSettings.employeeYears = Int(text) ?? 0
            case "nationalOnlyYears": self.spouseSettings.nationalOnlyYears = Int(text) ?? 0
            case "pensionStartAge":   self.spouseSettings.pensionStartAge = Int(text) ?? 65
            default: break
            }
            IncomeViewController.saveSpouseSettings(self.spouseSettings)
            self.tableView.reloadData()
        })
        present(alert, animated: true)
    }

    func showAddIncomeEventAlert(editing event: IncomeEvent? = nil) {
        let isEdit = event != nil
        let typeAlert = UIAlertController(
            title: isEdit ? "収入イベントを編集" : "収入イベントを追加",
            message: "タイプを選択してください",
            preferredStyle: .actionSheet
        )
        typeAlert.addAction(UIAlertAction(title: "一時金（◯歳に◯万円）", style: .default) { [weak self] _ in
            self?.showLumpSumAlert(editing: event)
        })
        typeAlert.addAction(UIAlertAction(title: "定期収入（◯歳〜◯歳・年◯万円）", style: .default) { [weak self] _ in
            self?.showRecurringAlert(editing: event)
        })
        typeAlert.addAction(UIAlertAction(title: "キャンセル", style: .cancel))
        present(typeAlert, animated: true)
    }

    func showLumpSumAlert(editing event: IncomeEvent? = nil) {
        let fmt = NumberFormatter()
        fmt.numberStyle = .decimal
        let alert = UIAlertController(title: "一時金", message: "名前・年齢・金額を入力", preferredStyle: .alert)
        alert.addTextField { tf in tf.placeholder = "名前（例：退職金）"; tf.text = event?.name ?? "" }
        alert.addTextField { tf in tf.placeholder = "受取年齢（例：60）"; tf.keyboardType = .numberPad; tf.text = event != nil ? "\(event!.age)" : "" }
        alert.addTextField { tf in
            tf.placeholder = "金額（例：5,000,000）"; tf.keyboardType = .decimalPad
            tf.text = event != nil ? (fmt.string(from: NSNumber(value: Int(event!.amount))) ?? "\(Int(event!.amount))") : ""
        }
        alert.addAction(UIAlertAction(title: "キャンセル", style: .cancel))
        alert.addAction(UIAlertAction(title: event != nil ? "更新" : "追加", style: .default) { [weak self] _ in
            guard let self = self,
                  let name = alert.textFields?[0].text, !name.isEmpty,
                  let ageText = alert.textFields?[1].text, let age = Int(ageText),
                  let amountText = alert.textFields?[2].text,
                  let amount = Double(amountText.replacingOccurrences(of: ",", with: "")) else { return }
            var updated = IncomeViewController.loadIncomeEvents()
            let newEvent = IncomeEvent(id: event?.id ?? UUID().uuidString, name: name, type: .lumpSum, age: age, endAge: 0, amount: amount)
            if let event = event, let idx = updated.firstIndex(where: { $0.id == event.id }) { updated[idx] = newEvent } else { updated.append(newEvent) }
            IncomeViewController.saveIncomeEvents(updated)
            self.incomeEvents = updated
            self.tableView.reloadData()
        })
        present(alert, animated: true)
    }

    func showRecurringAlert(editing event: IncomeEvent? = nil) {
        let fmt = NumberFormatter()
        fmt.numberStyle = .decimal
        let alert = UIAlertController(title: "定期収入", message: "名前・開始年齢・終了年齢・年額を入力", preferredStyle: .alert)
        alert.addTextField { tf in tf.placeholder = "名前（例：年金）"; tf.text = event?.name ?? "" }
        alert.addTextField { tf in tf.placeholder = "開始年齢（例：65）"; tf.keyboardType = .numberPad; tf.text = event != nil ? "\(event!.age)" : "" }
        alert.addTextField { tf in tf.placeholder = "終了年齢（例：85）"; tf.keyboardType = .numberPad; tf.text = event != nil && event!.endAge > 0 ? "\(event!.endAge)" : "" }
        alert.addTextField { tf in
            tf.placeholder = "年額（例：1,800,000）"; tf.keyboardType = .decimalPad
            tf.text = event != nil ? (fmt.string(from: NSNumber(value: Int(event!.amount))) ?? "\(Int(event!.amount))") : ""
        }
        alert.addAction(UIAlertAction(title: "キャンセル", style: .cancel))
        alert.addAction(UIAlertAction(title: event != nil ? "更新" : "追加", style: .default) { [weak self] _ in
            guard let self = self,
                  let name = alert.textFields?[0].text, !name.isEmpty,
                  let startText = alert.textFields?[1].text, let startAge = Int(startText),
                  let endText = alert.textFields?[2].text, let endAge = Int(endText),
                  let amountText = alert.textFields?[3].text,
                  let amount = Double(amountText.replacingOccurrences(of: ",", with: "")) else { return }
            var updated = IncomeViewController.loadIncomeEvents()
            let newEvent = IncomeEvent(id: event?.id ?? UUID().uuidString, name: name, type: .recurring, age: startAge, endAge: endAge, amount: amount)
            if let event = event, let idx = updated.firstIndex(where: { $0.id == event.id }) { updated[idx] = newEvent } else { updated.append(newEvent) }
            IncomeViewController.saveIncomeEvents(updated)
            self.incomeEvents = updated
            self.tableView.reloadData()
        })
        present(alert, animated: true)
    }

    // MARK: - キーボード
    @objc func keyboardWillShow(_ notification: Notification) {
        guard let keyboardFrame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
        tableView.contentInset = UIEdgeInsets(top: 0, left: 0, bottom: keyboardFrame.height + 8, right: 0)
        tableView.scrollIndicatorInsets = tableView.contentInset
        if let activeField = findActiveTextField(), let indexPath = findIndexPath(for: activeField) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { self.tableView.scrollToRow(at: indexPath, at: .bottom, animated: true) }
        }
    }

    @objc func keyboardWillHide(_ notification: Notification) {
        tableView.contentInset = .zero
        tableView.scrollIndicatorInsets = .zero
    }

    func findActiveTextField() -> UITextField? {
        for cell in tableView.visibleCells {
            if let c = cell as? IncomeCell, c.amountField.isFirstResponder { return c.amountField }
            if let c = cell as? GrossIncomeCell, c.amountField.isFirstResponder { return c.amountField }
        }
        return nil
    }

    func findIndexPath(for textField: UITextField) -> IndexPath? {
        for cell in tableView.visibleCells {
            if let c = cell as? IncomeCell, c.amountField === textField { return tableView.indexPath(for: c) }
            if let c = cell as? GrossIncomeCell, c.amountField === textField { return tableView.indexPath(for: c) }
        }
        return nil
    }

    // MARK: - Animated Spring Background
    private func applySpringBackground() {
        let size = UIScreen.main.bounds.size
        let w = size.width; let h = size.height

        // ① 静的ベース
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

        // ② スケールのみアニメーション（色の濃さそのまま、面積だけ変化）
        let orange = UIColor(red: 0.88, green: 0.38, blue: 0.00, alpha: 1)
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
            layer.frame = CGRect(x: s.cx * w - fw/2, y: s.cy * h - fh/2, width: fw, height: fh)
            layer.startPoint = CGPoint(x: 0.5, y: 0.5)
            layer.endPoint   = CGPoint(x: 1.0, y: 1.0)
            layer.colors = [
                orange.withAlphaComponent(0.38).cgColor,
                orange.withAlphaComponent(0.14).cgColor,
                UIColor.clear.cgColor,
            ]
            layer.locations = [0, 0.50, 1.0]
            view.layer.insertSublayer(layer, at: UInt32(i))

            let scaleAnim = CABasicAnimation(keyPath: "transform.scale")
            scaleAnim.fromValue      = 0.82
            scaleAnim.toValue        = 1.18
            scaleAnim.duration       = s.dur
            scaleAnim.beginTime      = CACurrentMediaTime() + s.delay
            scaleAnim.repeatCount    = .infinity
            scaleAnim.autoreverses   = true
            scaleAnim.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            layer.add(scaleAnim, forKey: "scale")
        }
    }
}

// MARK: - TableView
extension IncomeViewController: UITableViewDelegate, UITableViewDataSource {
    func numberOfSections(in tableView: UITableView) -> Int { return 7 }

    
    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        return nil
    }

    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        let titles = ["基本情報", "基本収入（月平均）", "年収サマリー", "年齢別年収(基本年収に入力した値に対して該当期間については上書き）", "年金設定（本人）", "配偶者", "収入イベント"]
        guard section < titles.count else { return nil }

        let container = UIView()
        container.backgroundColor = .clear

        let titleLabel = UILabel()
        titleLabel.text = titles[section]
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
        if section == 3 {
            let pensionAge = pensionSettings.pensionStartAge
            return "❗\(pensionAge)歳以降の年収は特に収入がある場合以外は0にしてください（年金収入は現役時収入を元に自動で加算されます）"
        }
        return nil
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch section {
        case 0: return 1
        case 1: return incomeCategories.count   // 手取り4項目のみ
        case 2: return 2                         // 現在年収 + 額面年収
        case 3: return ageIncomes.count + 1
        case 4: return 5
        case 5: return 9
        case 6: return incomeEvents.count + 1
        default: return 0
        }
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {

        // セクション0：現在の年齢
        if indexPath.section == 0 {
            let cell = UITableViewCell(style: .value1, reuseIdentifier: nil)
            cell.textLabel?.text = "現在の年齢"
            cell.textLabel?.font = UIFont.systemFont(ofSize: 16)
            cell.detailTextLabel?.text = "\(IncomeViewController.loadCurrentAge())歳"
            cell.detailTextLabel?.font = UIFont.systemFont(ofSize: 16)
            cell.accessoryType = .disclosureIndicator
            return cell
        }

        // セクション1：基本収入（手取り4項目）
        if indexPath.section == 1 {
            let cell = tableView.dequeueReusableCell(withIdentifier: "IncomeCell", for: indexPath) as! IncomeCell
            let item = incomeCategories[indexPath.row]
            let amount = IncomeViewController.loadIncome(category: item.name)
            cell.configure(category: item, amount: amount)
            cell.onAmountChanged = { [weak self] newAmount in
                guard let self = self else { return }
                IncomeViewController.saveIncome(category: item.name, amount: newAmount)
                self.updateTotals()
                self.tableView.reloadRows(at: [IndexPath(row: 0, section: 2)], with: .none)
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

        // セクション2：年収サマリー（現在年収 + 額面年収）
        if indexPath.section == 2 {
            if indexPath.row == 0 {
                let cell = tableView.dequeueReusableCell(withIdentifier: "CurrentIncomeCell", for: indexPath) as! CurrentIncomeCell
                let yearlyIncome = IncomeViewController.totalMonthlyIncome() * 12
                cell.leftLabel.text = "現在年収（自動計算）"
                cell.rightLabel.text = "¥\(Int(yearlyIncome / 10000))万円"
                return cell
            } else {
                let cell = tableView.dequeueReusableCell(withIdentifier: "GrossIncomeCell", for: indexPath) as! GrossIncomeCell
                let grossAmount = IncomeViewController.loadGrossYearlyIncome()
                cell.configure(amount: grossAmount)
                cell.onAmountChanged = { [weak self] newAmount in
                    IncomeViewController.saveGrossYearlyIncome(newAmount)
                    self?.tableView.reloadSections(IndexSet(integer: 4), with: .none)
                }
                cell.onInfoTapped = { [weak self] in
                    guard let self = self, let tip = TipsData.tip(for: "額面年収") else { return }
                    let alert = UIAlertController(title: "ⓘ 額面年収", message: tip.info, preferredStyle: .alert)
                    alert.addAction(UIAlertAction(title: "OK", style: .default))
                    self.present(alert, animated: true)
                }
                cell.onAverageTapped = { [weak self] in
                    guard let self = self, let tip = TipsData.tip(for: "額面年収") else { return }
                    let alert = UIAlertController(title: "≈ 額面年収の平均", message: "\(tip.average)\n\n出典：\(tip.source)", preferredStyle: .alert)
                    alert.addAction(UIAlertAction(title: "OK", style: .default))
                    self.present(alert, animated: true)
                }
                return cell
            }
        }

        // セクション3：年齢別年収
        if indexPath.section == 3 {
            if indexPath.row < ageIncomes.count {
                let ageItem = ageIncomes[indexPath.row]
                let cell = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
                cell.textLabel?.text = "\(ageItem.age)歳〜"
                cell.textLabel?.textColor = .secondaryLabel
                cell.textLabel?.font = UIFont.systemFont(ofSize: 15)
                // ✅ 手取り＋額面の両方を表示
                let hasGross = ageItem.grossYearlyAmount > 0
                let netText = "手取 ¥\(Int(ageItem.yearlyAmount / 10000))万円"
                let grossText = hasGross ? "　額面 ¥\(Int(ageItem.grossYearlyAmount / 10000))万円" : ""
                cell.detailTextLabel?.text = netText + grossText
                cell.detailTextLabel?.textColor = .label
                cell.detailTextLabel?.font = UIFont.systemFont(ofSize: 12)
                cell.accessoryType = .disclosureIndicator
                return cell
            }
            let cell = tableView.dequeueReusableCell(withIdentifier: "AddCell", for: indexPath)
            var config = cell.defaultContentConfiguration()
            config.text = "＋ 年齢別年収を追加"
            config.secondaryText = "（65歳からの年金は自動で反映されます）"
            config.textProperties.color = .systemBlue
            config.textProperties.alignment = .center
            config.secondaryTextProperties.color = .systemGray
            config.secondaryTextProperties.font = UIFont.systemFont(ofSize: 11)
            config.secondaryTextProperties.alignment = .center
            cell.contentConfiguration = config
            return cell
        }

        // セクション4：年金設定（本人）
        if indexPath.section == 4 {
            let pension = IncomeViewController.estimatedYearlyPension()
            let rows: [(String, String, String, String)] = [
                ("就労開始年齢", "\(pensionSettings.startWorkAge)歳", "startWorkAge", "就労開始年齢"),
                ("厚生年金加入予定年数", "\(pensionSettings.employeeYears)年", "employeeYears", "厚生年金加入予定年数"),
                ("国民年金のみ加入年数", "\(pensionSettings.nationalOnlyYears)年", "nationalOnlyYears", "国民年金のみ加入年数"),
                ("受給開始年齢", "\(pensionSettings.pensionStartAge)歳", "pensionStartAge", "受給開始年齢"),
                ("推定年金額（年額）", "", "", ""),
            ]
            let rowData = rows[indexPath.row]
            if indexPath.row == 4 {
                let cell = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
                cell.textLabel?.text = "推定年金額（年額）"
                cell.textLabel?.font = UIFont.boldSystemFont(ofSize: 15)
                cell.detailTextLabel?.text = "国民年金：¥\(Int(pension.national / 10000))万 ／ 厚生年金：¥\(Int(pension.employee / 10000))万"
                cell.detailTextLabel?.font = UIFont.systemFont(ofSize: 11)
                cell.detailTextLabel?.textColor = .secondaryLabel
                let rightLabel = UILabel()
                rightLabel.text = "¥\(Int(pension.total / 10000))万円/年"
                rightLabel.font = UIFont.boldSystemFont(ofSize: 15)
                rightLabel.textColor = .systemGreen
                rightLabel.sizeToFit()
                cell.accessoryView = rightLabel
                cell.selectionStyle = .none
                return cell
            }
            let cell = UITableViewCell(style: .value1, reuseIdentifier: nil)
            cell.textLabel?.text = rowData.0
            cell.textLabel?.font = UIFont.systemFont(ofSize: 15)
            cell.detailTextLabel?.text = rowData.1
            cell.detailTextLabel?.font = UIFont.boldSystemFont(ofSize: 15)
            cell.accessoryView = makeInfoAccessory(tipKey: rowData.3, for: cell)
            return cell
        }

        // セクション5：配偶者
        if indexPath.section == 5 {
            let spousePension = IncomeViewController.estimatedSpousePension()
            let spouseRows: [(String, String, String, String)] = [
                ("配偶者の現在年齢",     "\(spouseSettings.currentAge)歳",                            "currentAge",       "配偶者の現在年齢"),
                ("給与・月収",           "¥\(Int(spouseSettings.monthlyIncome).formatted())円/月",   "monthlyIncome",    "配偶者の給与・月収"),
                ("ボーナス（1回あたり）", "¥\(Int(spouseSettings.bonusAmount).formatted())円",        "bonusAmount",      "配偶者のボーナス"),
                ("ボーナス回数",         "年\(spouseSettings.bonusTimes)回",                         "bonusTimes",       ""),
                ("就労終了予定年齢",      "\(spouseSettings.workEndAge)歳",                           "workEndAge",       "就労終了予定年齢"),
                ("厚生年金加入予定年数",  "\(spouseSettings.employeeYears)年",                        "employeeYears",    "配偶者の厚生年金加入予定年数"),
                ("国民年金のみ加入年数",  "\(spouseSettings.nationalOnlyYears)年",                    "nationalOnlyYears","配偶者の国民年金のみ加入年数"),
                ("年金受給開始年齢",      "\(spouseSettings.pensionStartAge)歳",                      "pensionStartAge",  "配偶者の年金受給開始年齢"),
                ("推定年金額（年額）",    "",                                                         "",                 ""),
            ]
            let rowData = spouseRows[indexPath.row]
            if indexPath.row == 8 {
                let cell = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
                cell.textLabel?.text = "推定年金額（年額）"
                cell.textLabel?.font = UIFont.boldSystemFont(ofSize: 15)
                cell.detailTextLabel?.text = "国民年金：¥\(Int(spousePension.national / 10000))万 ／ 厚生年金：¥\(Int(spousePension.employee / 10000))万"
                cell.detailTextLabel?.font = UIFont.systemFont(ofSize: 11)
                cell.detailTextLabel?.textColor = .secondaryLabel
                let rightLabel = UILabel()
                rightLabel.text = "¥\(Int(spousePension.total / 10000))万円/年"
                rightLabel.font = UIFont.boldSystemFont(ofSize: 15)
                rightLabel.textColor = .systemGreen
                rightLabel.sizeToFit()
                cell.accessoryView = rightLabel
                cell.selectionStyle = .none
                return cell
            }
            let cell = UITableViewCell(style: .value1, reuseIdentifier: nil)
            cell.textLabel?.text = rowData.0
            cell.textLabel?.font = UIFont.systemFont(ofSize: 15)
            cell.detailTextLabel?.text = rowData.1
            cell.detailTextLabel?.font = UIFont.boldSystemFont(ofSize: 15)
            cell.accessoryView = makeInfoAccessory(tipKey: rowData.3, for: cell)
            return cell
        }

        // セクション6：収入イベント
        if indexPath.row == incomeEvents.count {
            let cell = tableView.dequeueReusableCell(withIdentifier: "AddCell", for: indexPath)
            var config = cell.defaultContentConfiguration()
            config.text = "＋ 収入イベントを追加"
            config.textProperties.color = .systemBlue
            config.textProperties.alignment = .center
            cell.contentConfiguration = config
            return cell
        }
        let cell = tableView.dequeueReusableCell(withIdentifier: "IncomeEventCell", for: indexPath) as! IncomeEventCell
        cell.configure(event: incomeEvents[indexPath.row])
        return cell
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        if indexPath.section == 4 && indexPath.row == 4 { return 56 }
        if indexPath.section == 5 && indexPath.row == 8 { return 56 }
        if indexPath.section == 3 && indexPath.row == ageIncomes.count { return 72 }
        return 60
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)

        if indexPath.section == 0 { showAgeAlert(); return }

        if indexPath.section == 1 {
            if indexPath.row < incomeCategories.count {
                let item = incomeCategories[indexPath.row]
                guard item.isBonus else { return }
                showBonusTimesAlert()
            }
            return
        }

        if indexPath.section == 2 { return } // 年収サマリーはタップ不要

        if indexPath.section == 3 {
            indexPath.row < ageIncomes.count ? showAgeIncomeAlert(editing: ageIncomes[indexPath.row]) : showAgeIncomeAlert()
            return
        }

        if indexPath.section == 4 {
            let fields = ["startWorkAge", "employeeYears", "nationalOnlyYears", "pensionStartAge", ""]
            let field = fields[indexPath.row]
            guard !field.isEmpty else { return }
            showPensionSettingAlert(field: field)
            return
        }

        if indexPath.section == 5 {
            let fields = ["currentAge", "monthlyIncome", "bonusAmount", "bonusTimes", "workEndAge", "employeeYears", "nationalOnlyYears", "pensionStartAge", ""]
            let field = fields[indexPath.row]
            guard !field.isEmpty else { return }
            showSpouseAlert(field: field)
            return
        }

        if indexPath.section == 6 {
            indexPath.row == incomeEvents.count ? showAddIncomeEventAlert() : showAddIncomeEventAlert(editing: incomeEvents[indexPath.row])
        }
    }

    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        if indexPath.section == 3 && editingStyle == .delete && indexPath.row < ageIncomes.count {
            ageIncomes.remove(at: indexPath.row)
            IncomeViewController.saveAgeIncomes(ageIncomes)
            tableView.deleteRows(at: [indexPath], with: .automatic)
            return
        }
        guard indexPath.section == 6, editingStyle == .delete, indexPath.row < incomeEvents.count else { return }
        incomeEvents.remove(at: indexPath.row)
        IncomeViewController.saveIncomeEvents(incomeEvents)
        tableView.deleteRows(at: [indexPath], with: .automatic)
    }

    func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool {
        if indexPath.section == 3 { return indexPath.row < ageIncomes.count }
        return indexPath.section == 6 && indexPath.row < incomeEvents.count
    }
}

// MARK: - IncomeCell
class IncomeCell: UITableViewCell {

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

    // ✅ 手取バッジ
    let tedoriBadge: UILabel = {
        let label = UILabel()
        label.text = "手取"
        label.font = UIFont.boldSystemFont(ofSize: 10)
        label.textColor = .white
        label.backgroundColor = .systemBlue
        label.layer.cornerRadius = 4
        label.clipsToBounds = true
        label.textAlignment = .center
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
        contentView.addSubview(categoryLabel)
        contentView.addSubview(subLabel)
        contentView.addSubview(infoButton)
        contentView.addSubview(avgButton)
        contentView.addSubview(tedoriBadge)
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

            tedoriBadge.trailingAnchor.constraint(equalTo: amountField.leadingAnchor, constant: -6),
            tedoriBadge.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            tedoriBadge.widthAnchor.constraint(equalToConstant: 36),
            tedoriBadge.heightAnchor.constraint(equalToConstant: 18),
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

    func configure(category: IncomeCategory, amount: Double) {
        categoryLabel.text = category.name
        amountField.text = amount > 0 ? formatNumber(amount) : ""
        if category.isBonus {
            let times = IncomeViewController.loadBonusTimes()
            yenLabel.text = "円/回"
            subLabel.text = "年\(times)回　→ 月割：¥\(Int(category.monthlyAmount).formatted())"
        } else {
            yenLabel.text = "円/月"
            subLabel.text = ""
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

// MARK: - ✅ GrossIncomeCell（額面年収手入力）
class GrossIncomeCell: UITableViewCell {

    var onAmountChanged: ((Double) -> Void)?

    let titleLabel: UILabel = {
        let label = UILabel()
        label.text = "額面年収"
        label.font = UIFont.systemFont(ofSize: 16)
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    let subLabel: UILabel = {
        let label = UILabel()
        label.text = "年金計算の基準に使用"
        label.font = UIFont.systemFont(ofSize: 11)
        label.textColor = .systemGray
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    // ✅ 額面バッジ
    let gakumenBadge: UILabel = {
        let label = UILabel()
        label.text = "額面"
        label.font = UIFont.boldSystemFont(ofSize: 10)
        label.textColor = .white
        label.backgroundColor = .systemGreen
        label.layer.cornerRadius = 4
        label.clipsToBounds = true
        label.textAlignment = .center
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
        label.text = "円/年"
        label.font = UIFont.systemFont(ofSize: 16)
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    var onInfoTapped: (() -> Void)?
    var onAverageTapped: (() -> Void)?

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

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none
        contentView.addSubview(titleLabel)
        contentView.addSubview(subLabel)
        contentView.addSubview(infoButton)
        contentView.addSubview(avgButton)
        contentView.addSubview(gakumenBadge)
        contentView.addSubview(amountField)
        contentView.addSubview(yenLabel)

        NSLayoutConstraint.activate([
            titleLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            titleLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 10),

            infoButton.leadingAnchor.constraint(equalTo: titleLabel.trailingAnchor, constant: 4),
            infoButton.centerYAnchor.constraint(equalTo: titleLabel.centerYAnchor),
            infoButton.widthAnchor.constraint(equalToConstant: 22),
            infoButton.heightAnchor.constraint(equalToConstant: 22),

            avgButton.leadingAnchor.constraint(equalTo: infoButton.trailingAnchor, constant: 2),
            avgButton.centerYAnchor.constraint(equalTo: titleLabel.centerYAnchor),
            avgButton.widthAnchor.constraint(equalToConstant: 22),
            avgButton.heightAnchor.constraint(equalToConstant: 22),

            subLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            subLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 2),

            yenLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            yenLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            amountField.trailingAnchor.constraint(equalTo: yenLabel.leadingAnchor, constant: -4),
            amountField.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            amountField.widthAnchor.constraint(equalToConstant: 130),

            gakumenBadge.trailingAnchor.constraint(equalTo: amountField.leadingAnchor, constant: -6),
            gakumenBadge.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            gakumenBadge.widthAnchor.constraint(equalToConstant: 36),
            gakumenBadge.heightAnchor.constraint(equalToConstant: 18),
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

    func configure(amount: Double) {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        amountField.text = amount > 0 ? (formatter.string(from: NSNumber(value: Int(amount))) ?? "") : ""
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

// MARK: - CurrentIncomeCell
class CurrentIncomeCell: UITableViewCell {

    let leftLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 16)
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    let rightLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.boldSystemFont(ofSize: 16)
        label.textColor = .systemBlue
        label.textAlignment = .right
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none
        contentView.addSubview(leftLabel)
        contentView.addSubview(rightLabel)
        NSLayoutConstraint.activate([
            leftLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            leftLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            rightLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            rightLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
        ])
    }
    required init?(coder: NSCoder) { fatalError() }
}

// MARK: - IncomeEventCell
class IncomeEventCell: UITableViewCell {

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
        label.font = UIFont.boldSystemFont(ofSize: 16)
        label.textColor = .systemBlue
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
        accessoryType = .disclosureIndicator
    }

    required init?(coder: NSCoder) { fatalError() }

    func configure(event: IncomeEvent) {
        nameLabel.text = event.name
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        let amountStr = formatter.string(from: NSNumber(value: Int(event.amount))) ?? "\(Int(event.amount))"
        switch event.type {
        case .lumpSum:
            detailLabel.text = "\(event.age)歳に一時金"
            amountLabel.text = "¥\(amountStr)"
        case .recurring:
            detailLabel.text = "\(event.age)歳〜\(event.endAge)歳"
            amountLabel.text = "年¥\(amountStr)"
        }
    }
}

// MARK: - InfoTapHandler
class InfoTapHandler: NSObject {
    static var key = "InfoTapHandlerKey"
    let action: () -> Void
    init(action: @escaping () -> Void) { self.action = action }
    @objc func tapped() { action() }
}
