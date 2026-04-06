import UIKit

class InvestmentSimulationViewController: UIViewController {

    // MARK: - 設定の保存
    static func save(_ key: String, _ value: Double) { UserDefaults.standard.set(value, forKey: key) }
    static func load(_ key: String, default def: Double) -> Double {
        let v = UserDefaults.standard.double(forKey: key); return v > 0 ? v : def
    }

    static var liquidAmount:   Double { get { load("liquid_amount",   default: 3_000_000) } set { save("liquid_amount",   newValue) } }
    static var savingsRate:    Double { get { load("savings_rate",    default: 0.5) }       set { save("savings_rate",    newValue) } }
    static var savingsAnnual:  Double { get { load("savings_annual",  default: 600_000) }   set { save("savings_annual",  newValue) } }
    static var savingsStartAge: Double { get { load("savings_start_age", default: 0) }      set { save("savings_start_age", newValue) } }
    static var savingsEndAge:   Double { get { load("savings_end_age",   default: 0) }      set { save("savings_end_age",   newValue) } }
    static var savingsWithdraw: Double { get { load("savings_withdraw",  default: 0) }      set { save("savings_withdraw",  newValue) } }
    static var savingsWdStart:  Double { get { load("savings_wd_start",  default: 0) }      set { save("savings_wd_start",  newValue) } }
    static var savingsWdEnd:    Double { get { load("savings_wd_end",    default: 0) }      set { save("savings_wd_end",    newValue) } }
    static var investRate:     Double { get { load("invest_rate",     default: 5.0) }       set { save("invest_rate",     newValue) } }
    static var investAnnual:   Double { get { load("invest_annual",   default: 600_000) }   set { save("invest_annual",   newValue) } }
    static var investStartAge:  Double { get { load("invest_start_age",  default: 0) }      set { save("invest_start_age",  newValue) } }
    static var investEndAge:    Double { get { load("invest_end_age",    default: 0) }      set { save("invest_end_age",    newValue) } }
    static var investWithdraw:  Double { get { load("invest_withdraw",   default: 0) }      set { save("invest_withdraw",   newValue) } }
    static var investWdStart:   Double { get { load("invest_wd_start",   default: 0) }      set { save("invest_wd_start",   newValue) } }
    static var investWdEnd:     Double { get { load("invest_wd_end",     default: 0) }      set { save("invest_wd_end",     newValue) } }

    // MARK: - UI
    let outerScroll: UIScrollView = { let v = UIScrollView(); v.translatesAutoresizingMaskIntoConstraints = false; v.showsVerticalScrollIndicator = false; return v }()
    let contentView: UIView       = { let v = UIView(); v.translatesAutoresizingMaskIntoConstraints = false; return v }()

    // カード
    func makeCard() -> UIView {
        let v = UIView(); v.backgroundColor = .secondarySystemGroupedBackground
        v.layer.cornerRadius = 12; v.translatesAutoresizingMaskIntoConstraints = false; return v
    }

    lazy var liquidCard   = makeCard()
    lazy var savingsCard  = makeCard()
    lazy var investCard   = makeCard()
    lazy var summaryCard  = makeCard()
    lazy var graphCard    = makeCard()

    // 流動性
    let liquidField  = makeAmountField()
    // 貯蓄性
    let savingsRateField   = makeRateField()
    let savingsAnnualField = makeAmountField()
    let savingsStartField  = makeAgeField()
    let savingsEndField    = makeAgeField()
    let savingsWithdrawField = makeAmountField()
    let savingsWdStartField  = makeAgeField()
    let savingsWdEndField    = makeAgeField()
    // 投資性
    let investRateField   = makeRateField()
    let investAnnualField  = makeAmountField()
    let investStartField  = makeAgeField()
    let investEndField    = makeAgeField()
    let investWithdrawField = makeAmountField()
    let investWdStartField  = makeAgeField()
    let investWdEndField    = makeAgeField()

    // サマリーラベル
    let summaryLabel: UILabel = { let l = UILabel(); l.font = UIFont.systemFont(ofSize: 13); l.numberOfLines = 0; l.translatesAutoresizingMaskIntoConstraints = false; return l }()

    // グラフ
    let yAxisView: InvestYAxisView   = { let v = InvestYAxisView(); v.translatesAutoresizingMaskIntoConstraints = false; v.backgroundColor = .secondarySystemGroupedBackground; return v }()
    let graphScrollView: UIScrollView = { let sv = UIScrollView(); sv.showsHorizontalScrollIndicator = true; sv.translatesAutoresizingMaskIntoConstraints = false; return sv }()
    let chartView: InvestChartView   = { let v = InvestChartView(); return v }()
    let crosshairLine = UIView()
    let infoPopup     = UILabel()

    static func makeAmountField() -> UITextField {
        let tf = UITextField(); tf.keyboardType = .decimalPad; tf.textAlignment = .right
        tf.font = UIFont.boldSystemFont(ofSize: 17); tf.borderStyle = .roundedRect
        tf.backgroundColor = .systemBackground; tf.translatesAutoresizingMaskIntoConstraints = false; return tf
    }
    static func makeRateField() -> UITextField {
        let tf = UITextField(); tf.keyboardType = .decimalPad; tf.textAlignment = .right
        tf.font = UIFont.boldSystemFont(ofSize: 17); tf.borderStyle = .roundedRect
        tf.backgroundColor = .systemBackground; tf.translatesAutoresizingMaskIntoConstraints = false; return tf
    }
    static func makeAgeField() -> UITextField {
        let tf = UITextField(); tf.keyboardType = .numberPad; tf.textAlignment = .right
        tf.font = UIFont.boldSystemFont(ofSize: 17); tf.borderStyle = .roundedRect
        tf.backgroundColor = .systemBackground; tf.translatesAutoresizingMaskIntoConstraints = false; return tf
    }

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setOrangeTitleView("投資シミュレーション")
        view.backgroundColor = .systemGroupedBackground
        buildUI()
        loadFields()
        setupToolbars()
        setupCrosshair()
        addHamburgerButton()
    }
    override func viewWillAppear(_ animated: Bool)     { super.viewWillAppear(animated);     updateAll() }
    override func viewDidLayoutSubviews()              { super.viewDidLayoutSubviews();       updateAll() }

    // MARK: - UI構築
    func buildUI() {
        view.addSubview(outerScroll)
        outerScroll.addSubview(contentView)

        // カードを追加
        [liquidCard, savingsCard, investCard, summaryCard, graphCard].forEach { contentView.addSubview($0) }

        // グラフカード内
        graphCard.addSubview(yAxisView)
        graphCard.addSubview(graphScrollView)
        graphScrollView.addSubview(chartView)

        // サマリーカード
        summaryCard.addSubview(summaryLabel)

        NSLayoutConstraint.activate([
            outerScroll.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            outerScroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            outerScroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            outerScroll.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            contentView.topAnchor.constraint(equalTo: outerScroll.topAnchor),
            contentView.leadingAnchor.constraint(equalTo: outerScroll.leadingAnchor),
            contentView.trailingAnchor.constraint(equalTo: outerScroll.trailingAnchor),
            contentView.bottomAnchor.constraint(equalTo: outerScroll.bottomAnchor),
            contentView.widthAnchor.constraint(equalTo: outerScroll.widthAnchor),
        ])

        // カードのレイアウト
        let margin: CGFloat = 16
        let gap: CGFloat    = 10

        buildLiquidCard()
        buildSavingsCard()
        buildInvestCard()

        NSLayoutConstraint.activate([
            liquidCard.topAnchor.constraint(equalTo: contentView.topAnchor, constant: margin),
            liquidCard.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: margin),
            liquidCard.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -margin),
            liquidCard.heightAnchor.constraint(equalToConstant: 72),

            savingsCard.topAnchor.constraint(equalTo: liquidCard.bottomAnchor, constant: gap),
            savingsCard.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: margin),
            savingsCard.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -margin),
            savingsCard.heightAnchor.constraint(equalToConstant: 200),

            investCard.topAnchor.constraint(equalTo: savingsCard.bottomAnchor, constant: gap),
            investCard.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: margin),
            investCard.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -margin),
            investCard.heightAnchor.constraint(equalToConstant: 200),

            summaryCard.topAnchor.constraint(equalTo: investCard.bottomAnchor, constant: gap),
            summaryCard.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: margin),
            summaryCard.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -margin),
            summaryCard.heightAnchor.constraint(equalToConstant: 90),

            summaryLabel.topAnchor.constraint(equalTo: summaryCard.topAnchor, constant: 12),
            summaryLabel.leadingAnchor.constraint(equalTo: summaryCard.leadingAnchor, constant: 16),
            summaryLabel.trailingAnchor.constraint(equalTo: summaryCard.trailingAnchor, constant: -16),

            graphCard.topAnchor.constraint(equalTo: summaryCard.bottomAnchor, constant: gap),
            graphCard.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: margin),
            graphCard.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -margin),
            graphCard.heightAnchor.constraint(equalToConstant: 300),
            graphCard.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -margin),

            yAxisView.topAnchor.constraint(equalTo: graphCard.topAnchor, constant: 8),
            yAxisView.leadingAnchor.constraint(equalTo: graphCard.leadingAnchor),
            yAxisView.widthAnchor.constraint(equalToConstant: 50),
            yAxisView.bottomAnchor.constraint(equalTo: graphCard.bottomAnchor, constant: -8),

            graphScrollView.topAnchor.constraint(equalTo: graphCard.topAnchor, constant: 8),
            graphScrollView.leadingAnchor.constraint(equalTo: yAxisView.trailingAnchor),
            graphScrollView.trailingAnchor.constraint(equalTo: graphCard.trailingAnchor),
            graphScrollView.bottomAnchor.constraint(equalTo: graphCard.bottomAnchor, constant: -8),
        ])
    }

    func addSeparator(to card: UIView, topConstant: CGFloat) {
        let line = UIView(); line.backgroundColor = .systemGray4; line.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(line)
        NSLayoutConstraint.activate([
            line.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            line.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            line.topAnchor.constraint(equalTo: card.topAnchor, constant: topConstant),
            line.heightAnchor.constraint(equalToConstant: 0.5),
        ])
    }

    func addAgeRangeRow(to card: UIView, startField: UITextField, endField: UITextField, topConstant: CGFloat) {
        let lbl = UILabel(); lbl.text = "積立期間"; lbl.font = UIFont.systemFont(ofSize: 13); lbl.textColor = .secondaryLabel; lbl.translatesAutoresizingMaskIntoConstraints = false
        let fromLbl = UILabel(); fromLbl.text = "歳〜"; fromLbl.font = UIFont.systemFont(ofSize: 14); fromLbl.translatesAutoresizingMaskIntoConstraints = false
        let toLbl = UILabel(); toLbl.text = "歳"; toLbl.font = UIFont.systemFont(ofSize: 14); toLbl.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(lbl); card.addSubview(startField); card.addSubview(fromLbl); card.addSubview(endField); card.addSubview(toLbl)
        NSLayoutConstraint.activate([
            lbl.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            lbl.centerYAnchor.constraint(equalTo: card.topAnchor, constant: topConstant),
            toLbl.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            toLbl.centerYAnchor.constraint(equalTo: card.topAnchor, constant: topConstant),
            endField.trailingAnchor.constraint(equalTo: toLbl.leadingAnchor, constant: -4),
            endField.centerYAnchor.constraint(equalTo: card.topAnchor, constant: topConstant),
            endField.widthAnchor.constraint(equalToConstant: 70),
            endField.heightAnchor.constraint(equalToConstant: 30),
            fromLbl.trailingAnchor.constraint(equalTo: endField.leadingAnchor, constant: -4),
            fromLbl.centerYAnchor.constraint(equalTo: card.topAnchor, constant: topConstant),
            startField.trailingAnchor.constraint(equalTo: fromLbl.leadingAnchor, constant: -4),
            startField.centerYAnchor.constraint(equalTo: card.topAnchor, constant: topConstant),
            startField.widthAnchor.constraint(equalToConstant: 70),
            startField.heightAnchor.constraint(equalToConstant: 30),
        ])
    }

    func addCardRow(to card: UIView, title: String, field: UITextField, unit: String, topConstant: CGFloat) {
        let lbl = UILabel(); lbl.text = title; lbl.font = UIFont.systemFont(ofSize: 13); lbl.textColor = .secondaryLabel; lbl.translatesAutoresizingMaskIntoConstraints = false
        let unitLbl = UILabel(); unitLbl.text = unit; unitLbl.font = UIFont.systemFont(ofSize: 14); unitLbl.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(lbl); card.addSubview(field); card.addSubview(unitLbl)
        NSLayoutConstraint.activate([
            lbl.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            lbl.centerYAnchor.constraint(equalTo: card.topAnchor, constant: topConstant),
            unitLbl.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            unitLbl.centerYAnchor.constraint(equalTo: card.topAnchor, constant: topConstant),
            field.trailingAnchor.constraint(equalTo: unitLbl.leadingAnchor, constant: -6),
            field.centerYAnchor.constraint(equalTo: card.topAnchor, constant: topConstant),
            field.widthAnchor.constraint(equalToConstant: 110),
            field.heightAnchor.constraint(equalToConstant: 34),
        ])
    }

    func buildLiquidCard() {
        let title = UILabel(); title.text = "🔵 流動性（常に手元に置く金額）"; title.font = UIFont.boldSystemFont(ofSize: 13); title.textColor = .systemBlue; title.translatesAutoresizingMaskIntoConstraints = false
        let unit  = UILabel(); unit.text = "円"; unit.font = UIFont.systemFont(ofSize: 14); unit.translatesAutoresizingMaskIntoConstraints = false
        liquidCard.addSubview(title); liquidCard.addSubview(liquidField); liquidCard.addSubview(unit)
        NSLayoutConstraint.activate([
            title.leadingAnchor.constraint(equalTo: liquidCard.leadingAnchor, constant: 16),
            title.topAnchor.constraint(equalTo: liquidCard.topAnchor, constant: 12),
            unit.trailingAnchor.constraint(equalTo: liquidCard.trailingAnchor, constant: -16),
            unit.bottomAnchor.constraint(equalTo: liquidCard.bottomAnchor, constant: -14),
            liquidField.trailingAnchor.constraint(equalTo: unit.leadingAnchor, constant: -6),
            liquidField.bottomAnchor.constraint(equalTo: liquidCard.bottomAnchor, constant: -10),
            liquidField.widthAnchor.constraint(equalToConstant: 150),
            liquidField.heightAnchor.constraint(equalToConstant: 34),
        ])
    }

    func buildSavingsCard() {
        let title = UILabel(); title.text = "🟡 貯蓄性（低リスク・確実な積立）"; title.font = UIFont.boldSystemFont(ofSize: 13); title.textColor = .systemOrange; title.translatesAutoresizingMaskIntoConstraints = false
        savingsCard.addSubview(title)
        NSLayoutConstraint.activate([
            title.leadingAnchor.constraint(equalTo: savingsCard.leadingAnchor, constant: 16),
            title.topAnchor.constraint(equalTo: savingsCard.topAnchor, constant: 10),
        ])
        addCardRow(to: savingsCard, title: "期待収益率", field: savingsRateField, unit: "% / 年", topConstant: 45)
        addCardRow(to: savingsCard, title: "年間積立額", field: savingsAnnualField, unit: "円 / 年", topConstant: 78)
        addAgeRangeRow(to: savingsCard, startField: savingsStartField, endField: savingsEndField, topConstant: 111)
        addSeparator(to: savingsCard, topConstant: 128)
        addCardRow(to: savingsCard, title: "取り崩し額", field: savingsWithdrawField, unit: "円 / 年", topConstant: 150)
        addAgeRangeRow(to: savingsCard, startField: savingsWdStartField, endField: savingsWdEndField, topConstant: 183)
    }

    func buildInvestCard() {
        let title = UILabel(); title.text = "🟢 投資性（高リスク・高リターン）"; title.font = UIFont.boldSystemFont(ofSize: 13); title.textColor = .systemGreen; title.translatesAutoresizingMaskIntoConstraints = false
        investCard.addSubview(title)
        NSLayoutConstraint.activate([
            title.leadingAnchor.constraint(equalTo: investCard.leadingAnchor, constant: 16),
            title.topAnchor.constraint(equalTo: investCard.topAnchor, constant: 10),
        ])
        addCardRow(to: investCard, title: "期待収益率", field: investRateField, unit: "% / 年", topConstant: 45)
        addCardRow(to: investCard, title: "年間積立額", field: investAnnualField, unit: "円 / 年", topConstant: 78)
        addAgeRangeRow(to: investCard, startField: investStartField, endField: investEndField, topConstant: 111)
        addSeparator(to: investCard, topConstant: 128)
        addCardRow(to: investCard, title: "取り崩し額", field: investWithdrawField, unit: "円 / 年", topConstant: 150)
        addAgeRangeRow(to: investCard, startField: investWdStartField, endField: investWdEndField, topConstant: 183)
    }

    func loadFields() {
        let fmt = NumberFormatter(); fmt.numberStyle = .decimal
        let S = InvestmentSimulationViewController.self
        liquidField.text          = fmt.string(from: NSNumber(value: Int(S.liquidAmount))) ?? ""
        savingsRateField.text     = "\(S.savingsRate)"
        savingsAnnualField.text   = fmt.string(from: NSNumber(value: Int(S.savingsAnnual))) ?? ""
        savingsStartField.text    = S.savingsStartAge > 0 ? "\(Int(S.savingsStartAge))" : ""
        savingsEndField.text      = S.savingsEndAge   > 0 ? "\(Int(S.savingsEndAge))"   : ""
        savingsWithdrawField.text = fmt.string(from: NSNumber(value: Int(S.savingsWithdraw))) ?? ""
        savingsWdStartField.text  = S.savingsWdStart  > 0 ? "\(Int(S.savingsWdStart))"  : ""
        savingsWdEndField.text    = S.savingsWdEnd    > 0 ? "\(Int(S.savingsWdEnd))"    : ""
        investRateField.text      = "\(S.investRate)"
        investAnnualField.text    = fmt.string(from: NSNumber(value: Int(S.investAnnual))) ?? ""
        investStartField.text     = S.investStartAge  > 0 ? "\(Int(S.investStartAge))"  : ""
        investEndField.text       = S.investEndAge    > 0 ? "\(Int(S.investEndAge))"    : ""
        investWithdrawField.text  = fmt.string(from: NSNumber(value: Int(S.investWithdraw))) ?? ""
        investWdStartField.text   = S.investWdStart   > 0 ? "\(Int(S.investWdStart))"   : ""
        investWdEndField.text     = S.investWdEnd     > 0 ? "\(Int(S.investWdEnd))"     : ""
    }

    func setupToolbars() {
        let fields: [UITextField] = [
            liquidField,
            savingsRateField, savingsAnnualField, savingsStartField, savingsEndField,
            savingsWithdrawField, savingsWdStartField, savingsWdEndField,
            investRateField, investAnnualField, investStartField, investEndField,
            investWithdrawField, investWdStartField, investWdEndField
        ]
        for field in fields {
            let tb = UIToolbar(); tb.sizeToFit()
            let done = UIBarButtonItem(title: "完了", style: .done, target: self, action: #selector(dismissKeyboard))
            tb.items = [UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil), done]
            field.inputAccessoryView = tb
            field.addTarget(self, action: #selector(anyFieldChanged), for: .editingChanged)
        }
    }

    @objc func anyFieldChanged() { updateAll() }
    @objc func dismissKeyboard() { view.endEditing(true); saveFields() }
    @objc func liquidDone()       { liquidField.resignFirstResponder();        saveFields() }
    @objc func savingsRateDone()  { savingsRateField.resignFirstResponder();   saveFields() }
    @objc func savingsAnnualDone(){ savingsAnnualField.resignFirstResponder(); saveFields() }
    @objc func investRateDone()   { investRateField.resignFirstResponder();    saveFields() }
    @objc func investAnnualDone() { investAnnualField.resignFirstResponder();  saveFields() }

    func saveFields() {
        let raw  = { (tf: UITextField) -> Double in Double(tf.text?.replacingOccurrences(of: ",", with: "") ?? "") ?? 0 }
        let rawI = { (tf: UITextField) -> Double in Double(tf.text ?? "") ?? 0 }
        let S = InvestmentSimulationViewController.self
        S.liquidAmount    = raw(liquidField)
        S.savingsRate     = raw(savingsRateField)
        S.savingsAnnual   = raw(savingsAnnualField)
        S.savingsStartAge = rawI(savingsStartField)
        S.savingsEndAge   = rawI(savingsEndField)
        S.savingsWithdraw = raw(savingsWithdrawField)
        S.savingsWdStart  = rawI(savingsWdStartField)
        S.savingsWdEnd    = rawI(savingsWdEndField)
        S.investRate      = raw(investRateField)
        S.investAnnual    = raw(investAnnualField)
        S.investStartAge  = rawI(investStartField)
        S.investEndAge    = rawI(investEndField)
        S.investWithdraw  = raw(investWithdrawField)
        S.investWdStart   = rawI(investWdStartField)
        S.investWdEnd     = rawI(investWdEndField)
    }

    // MARK: - クロスヘア
    func setupCrosshair() {
        crosshairLine.backgroundColor = UIColor.label.withAlphaComponent(0.5)
        crosshairLine.alpha = 0
        graphScrollView.addSubview(crosshairLine)
        infoPopup.backgroundColor = UIColor.label.withAlphaComponent(0.85)
        infoPopup.textColor = .systemBackground; infoPopup.font = UIFont.boldSystemFont(ofSize: 11)
        infoPopup.layer.cornerRadius = 8; infoPopup.clipsToBounds = true
        infoPopup.textAlignment = .center; infoPopup.numberOfLines = 0; infoPopup.alpha = 0
        graphScrollView.addSubview(infoPopup)
        let lp = UILongPressGestureRecognizer(target: self, action: #selector(handleCrosshair(_:)))
        lp.minimumPressDuration = 0.2
        chartView.addGestureRecognizer(lp)
    }

    @objc func handleCrosshair(_ gesture: UILongPressGestureRecognizer) {
        let touchX = gesture.location(in: chartView).x
        let count = chartView.assetData.count
        guard count > 0 else { return }
        let index = max(0, min(count - 1, Int((touchX - chartView.leftPadding) / (chartView.barWidth + chartView.spacing))))
        switch gesture.state {
        case .began, .changed:
            graphScrollView.isScrollEnabled = false
            let asset   = chartView.assetData[index]
            let savings = index < chartView.savingsData.count ? chartView.savingsData[index] : 0
            let invest  = index < chartView.investData.count  ? chartView.investData[index]  : 0
            let label   = chartView.labels[index]
            let fmt = NumberFormatter(); fmt.numberStyle = .decimal
            let aStr = fmt.string(from: NSNumber(value: Int(asset / 10000)))   ?? "-"
            let sStr = fmt.string(from: NSNumber(value: Int(savings / 10000))) ?? "-"
            let iStr = fmt.string(from: NSNumber(value: Int(invest / 10000)))  ?? "-"
            let x = chartView.leftPadding + CGFloat(index) * (chartView.barWidth + chartView.spacing) + chartView.barWidth / 2
            let gh = chartView.frame.height
            crosshairLine.frame = CGRect(x: x - 0.5, y: 0, width: 1, height: gh)
            crosshairLine.alpha = 1
            infoPopup.text = "\(label)\n資産 ¥\(aStr)万\n貯蓄 ¥\(sStr)万\n投資 ¥\(iStr)万\n合計 ¥\(fmt.string(from: NSNumber(value: Int((asset+savings+invest)/10000))) ?? "-")万"
            let pw: CGFloat = 110, ph: CGFloat = 88
            var popX = x + 14; if popX + pw > chartView.frame.width { popX = x - pw - 14 }
            infoPopup.frame = CGRect(x: popX, y: gh * 0.05, width: pw, height: ph)
            infoPopup.alpha = 1
        case .ended, .cancelled, .failed:
            graphScrollView.isScrollEnabled = true
            UIView.animate(withDuration: 0.25) { self.crosshairLine.alpha = 0; self.infoPopup.alpha = 0 }
        default: break
        }
    }

    // MARK: - データ更新
    func updateAll() {
        saveFields()
        let liquid  = InvestmentSimulationViewController.liquidAmount
        let sRate   = InvestmentSimulationViewController.savingsRate / 100.0
        let sAnnual = InvestmentSimulationViewController.savingsAnnual
        let iRate   = InvestmentSimulationViewController.investRate / 100.0
        let iAnnual = InvestmentSimulationViewController.investAnnual

        let currentAge = IncomeViewController.loadCurrentAge()
        let endAge = 88
        let years = max(endAge - currentAge, 1)
        let labels = (0..<years).map { "\(currentAge + $0)歳" }

        // 累計資産・貯蓄性・投資性を同時に計算
        var (assetData, savingsData, investData, totalData) = buildSimData(
            sRate: sRate, sAnnual: sAnnual, iRate: iRate, iAnnual: iAnnual
        )

        // サマリー
        let fmt = NumberFormatter(); fmt.numberStyle = .decimal
        let f = { (v: Double) -> String in fmt.string(from: NSNumber(value: Int(v / 10000))) ?? "-" }
        let finalAsset   = assetData.last   ?? 0
        let finalSavings = savingsData.last  ?? 0
        let finalInvest  = investData.last   ?? 0
        let finalTotal   = totalData.last    ?? 0

        let attr = NSMutableAttributedString()
        let add = { (text: String, color: UIColor, bold: Bool) in
            attr.append(NSAttributedString(string: text, attributes: [
                .font: bold ? UIFont.boldSystemFont(ofSize: 13) : UIFont.systemFont(ofSize: 11),
                .foregroundColor: color
            ]))
        }
        add("🔵 資産 ¥\(f(finalAsset))万　", .systemBlue, true)
        add("🟡 貯蓄 ¥\(f(finalSavings))万　", .systemOrange, true)
        add("🟢 投資 ¥\(f(finalInvest))万\n", .systemGreen, true)
        add("合計 ¥\(f(finalTotal))万（88歳時）　※赤字年は積立ストップ・運用継続", .secondaryLabel, false)
        summaryLabel.attributedText = attr

        // グラフ更新
        let availableWidth = graphScrollView.bounds.width
        guard availableWidth > 0, !assetData.isEmpty else { return }

        let spacing: CGFloat = 4, leftPadding: CGFloat = 10
        let barWidth: CGFloat = max(4, (availableWidth - leftPadding - spacing * CGFloat(years - 1)) / CGFloat(years))
        let graphWidth = leftPadding + CGFloat(years) * (barWidth + spacing) - spacing
        let graphHeight = graphScrollView.bounds.height

        let stackedMax = zip(savingsData, investData).map { $0 + $1 }.max() ?? 0
        let maxVal = max((totalData.max() ?? 1), (assetData.max() ?? 1), stackedMax, liquid * 1.2)
        let minVal = min((assetData.min() ?? 0), 0)
        let niceMax = ceil(maxVal / 1_000_000) * 1_000_000
        let niceMin = minVal < 0 ? floor(minVal / 1_000_000) * 1_000_000 : 0

        yAxisView.maxValue   = niceMax
        yAxisView.minValue   = niceMin
        yAxisView.graphHeight = graphHeight
        yAxisView.setNeedsDisplay()

        chartView.frame = CGRect(x: 0, y: 0, width: max(graphWidth, availableWidth), height: graphHeight)
        graphScrollView.contentSize = CGSize(width: max(graphWidth, availableWidth), height: graphHeight)

        chartView.assetData   = assetData
        chartView.savingsData = savingsData
        chartView.investData  = investData
        chartView.totalData   = totalData
        chartView.labels      = labels
        chartView.barWidth    = barWidth
        chartView.spacing     = spacing
        chartView.leftPadding = leftPadding
        chartView.maxValue    = niceMax
        chartView.minValue    = niceMin
        chartView.liquidAmount = liquid
        chartView.setNeedsDisplay()

        graphScrollView.bringSubviewToFront(crosshairLine)
        graphScrollView.bringSubviewToFront(infoPopup)
    }

    // 累計資産から積立分を差し引きながら計算
    func buildSimData(sRate: Double, sAnnual: Double, iRate: Double, iAnnual: Double)
        -> (asset: [Double], savings: [Double], invest: [Double], total: [Double]) {
        let currentAge = IncomeViewController.loadCurrentAge()
        let endAge = 88
        let incomeEvents = IncomeViewController.loadIncomeEvents()
        let expenseEvents = InputViewController.loadEvents()
        var asset = ForecastViewController.loadCurrentAsset()
        var savingsPool: Double = 0
        var investPool:  Double = 0
        var assetArr: [Double] = [], savingsArr: [Double] = [], investArr: [Double] = [], totalArr: [Double] = []

        let sStart = Int(InvestmentSimulationViewController.savingsStartAge)
        let sEnd   = Int(InvestmentSimulationViewController.savingsEndAge)
        let iStart = Int(InvestmentSimulationViewController.investStartAge)
        let iEnd   = Int(InvestmentSimulationViewController.investEndAge)
        let sWdAmount = InvestmentSimulationViewController.savingsWithdraw
        let sWdStart  = Int(InvestmentSimulationViewController.savingsWdStart)
        let sWdEnd    = Int(InvestmentSimulationViewController.savingsWdEnd)
        let iWdAmount = InvestmentSimulationViewController.investWithdraw
        let iWdStart  = Int(InvestmentSimulationViewController.investWdStart)
        let iWdEnd    = Int(InvestmentSimulationViewController.investWdEnd)

        for i in 0..<max(endAge - currentAge, 1) {
            let age = currentAge + i
            var income = IncomeViewController.yearlyIncomeAt(age: age)
            for event in incomeEvents {
                switch event.type {
                case .lumpSum:   if event.age == age { income += event.amount }
                case .recurring: if age >= event.age && age <= event.endAge { income += event.amount }
                }
            }
            var expense = InputViewController.totalMonthlyExpenseAt(age: age) * 12
            for event in expenseEvents {
                let start = event.startAge > 0 ? event.startAge : currentAge
                if age >= start && event.years > 0 && (age - start) % event.years == 0 { expense += event.amount }
            }
            expense += InputViewController.yearlyEducationExpense(atParentAge: age)

            let balance = income - expense
            asset += balance

            // 積立（年齢範囲内のみ）
            let inSavingsRange = (sStart == 0 || age >= sStart) && (sEnd == 0 || age <= sEnd)
            let inInvestRange  = (iStart == 0 || age >= iStart) && (iEnd == 0 || age <= iEnd)
            if inSavingsRange { asset -= sAnnual; savingsPool = savingsPool * (1 + sRate) + sAnnual }
            else               { savingsPool = savingsPool * (1 + sRate) }
            if inInvestRange  { asset -= iAnnual; investPool  = investPool  * (1 + iRate)  + iAnnual }
            else               { investPool  = investPool  * (1 + iRate) }

            // 取り崩し（年齢範囲内のみ・プールから差し引き→資産に加算）
            let inSWdRange = sWdAmount > 0 && (sWdStart == 0 || age >= sWdStart) && (sWdEnd == 0 || age <= sWdEnd)
            let inIWdRange = iWdAmount > 0 && (iWdStart == 0 || age >= iWdStart) && (iWdEnd == 0 || age <= iWdEnd)
            if inSWdRange {
                let actual = min(sWdAmount, savingsPool)
                savingsPool -= actual
                asset += actual
            }
            if inIWdRange {
                let actual = min(iWdAmount, investPool)
                investPool -= actual
                asset += actual
            }

            assetArr.append(asset)
            savingsArr.append(savingsPool)
            investArr.append(investPool)
            totalArr.append(asset + savingsPool + investPool)
        }
        return (assetArr, savingsArr, investArr, totalArr)
    }
}

// MARK: - InvestYAxisView
class InvestYAxisView: UIView {
    var maxValue: Double = 1
    var minValue: Double = 0
    var graphHeight: CGFloat = 400

    override func draw(_ rect: CGRect) {
        UIColor.secondarySystemGroupedBackground.setFill(); UIBezierPath(rect: rect).fill()
        let tp: CGFloat = 20, bp: CGFloat = 30, dh = graphHeight - tp - bp
        let totalRange = maxValue - minValue
        let step: Double = 1_000_000
        let minStep = Int(floor(minValue / step))
        let maxStep = Int(ceil(maxValue / step))
        for i in minStep...maxStep {
            let value = step * Double(i)
            let ratio = (value - minValue) / totalRange
            let y = tp + dh - CGFloat(ratio) * dh
            let text = value >= 0 ? "¥\(Int(value / 10000))万" : "-¥\(Int(abs(value) / 10000))万"
            let color: UIColor = value < 0 ? .systemRed : .secondaryLabel
            let attrs: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 9), .foregroundColor: color]
            let size = (text as NSString).size(withAttributes: attrs)
            (text as NSString).draw(at: CGPoint(x: rect.width - size.width - 2, y: y - 6), withAttributes: attrs)
        }
    }
}

// MARK: - InvestChartView
class InvestChartView: UIView {
    var assetData:   [Double] = []
    var savingsData: [Double] = []
    var investData:  [Double] = []
    var totalData:   [Double] = []
    var labels:      [String] = []
    var barWidth:    CGFloat = 8
    var spacing:     CGFloat = 4
    var leftPadding: CGFloat = 10
    var maxValue:    Double  = 1
    var minValue:    Double  = 0
    var liquidAmount: Double = 3_000_000

    override func draw(_ rect: CGRect) {
        guard !assetData.isEmpty else { return }
        UIColor.systemBackground.setFill(); UIBezierPath(rect: rect).fill()
        let tp: CGFloat = 20, bp: CGFloat = 30, gh = rect.height - tp - bp
        let totalRange = maxValue - minValue

        // グリッド
        let step: Double = 1_000_000
        let minStep = Int(floor(minValue / step))
        let maxStep = Int(ceil(maxValue / step))
        for i in minStep...maxStep {
            let value = step * Double(i)
            let ratio = (value - minValue) / totalRange
            let y = tp + gh - CGFloat(ratio) * gh
            let p = UIBezierPath()
            (value == 0 ? UIColor.systemGray3 : UIColor.systemGray5).setStroke()
            p.lineWidth = value == 0 ? 1.0 : 0.5
            p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: rect.width, y: y)); p.stroke()
        }

        // ゼロライン（太め）
        let zeroRatio = (0.0 - minValue) / totalRange
        let zeroY = tp + gh - CGFloat(zeroRatio) * gh

        // 流動性ライン（点線）
        let liqRatio = (liquidAmount - minValue) / totalRange
        let liqY = tp + gh - CGFloat(liqRatio) * gh
        let lp2 = UIBezierPath(); UIColor.systemBlue.withAlphaComponent(0.4).setStroke()
        lp2.lineWidth = 1.5; lp2.setLineDash([6, 4], count: 2, phase: 0)
        lp2.move(to: CGPoint(x: 0, y: liqY)); lp2.addLine(to: CGPoint(x: rect.width, y: liqY)); lp2.stroke()

        // 資産棒グラフ（通常：青＋緑、警告：赤、マイナス：濃い赤）
        for (i, asset) in assetData.enumerated() {
            let x = leftPadding + CGFloat(i) * (barWidth + spacing)
            let isBelowLiquid = asset < liquidAmount

            if asset >= 0 {
                let assetRatio = CGFloat((asset - minValue) / totalRange)
                let totalH = assetRatio * gh - CGFloat((0.0 - minValue) / totalRange) * gh
                let liqRatioH = CGFloat((min(liquidAmount, asset) - minValue) / totalRange) * gh - CGFloat((0.0 - minValue) / totalRange) * gh
                let liqH = max(0, liqRatioH)
                let invH = max(0, totalH - liqH)

                if isBelowLiquid {
                    UIColor.systemRed.withAlphaComponent(0.75).setFill()
                    UIBezierPath(roundedRect: CGRect(x: x, y: zeroY - totalH, width: barWidth, height: totalH), cornerRadius: 1).fill()
                } else {
                    if invH > 0 {
                        UIColor.systemGreen.withAlphaComponent(0.5).setFill()
                        UIBezierPath(roundedRect: CGRect(x: x, y: zeroY - totalH, width: barWidth, height: invH), cornerRadius: 1).fill()
                    }
                    if liqH > 0 {
                        UIColor.systemBlue.withAlphaComponent(0.5).setFill()
                        UIBezierPath(roundedRect: CGRect(x: x, y: zeroY - liqH, width: barWidth, height: liqH), cornerRadius: 1).fill()
                    }
                }
            } else {
                // マイナス→ゼロラインより下に赤棒
                let negH = CGFloat(abs(asset) / totalRange) * gh
                UIColor.systemRed.withAlphaComponent(0.85).setFill()
                UIBezierPath(roundedRect: CGRect(x: x, y: zeroY, width: barWidth, height: negH), cornerRadius: 1).fill()
            }
        }

        // 貯蓄性ライン（オレンジ）
        if !savingsData.isEmpty {
            let path = UIBezierPath(); UIColor.systemOrange.setStroke(); path.lineWidth = 2
            for (i, val) in savingsData.enumerated() {
                let x = leftPadding + CGFloat(i) * (barWidth + spacing) + barWidth / 2
                let y = tp + gh - CGFloat((min(val, maxValue) - minValue) / totalRange) * gh
                if i == 0 { path.move(to: CGPoint(x: x, y: y)) } else { path.addLine(to: CGPoint(x: x, y: y)) }
            }
            path.stroke()
        }

        // 投資性ライン（緑）＝貯蓄性 + 投資性の積み上げ
        if !investData.isEmpty && !savingsData.isEmpty {
            let path = UIBezierPath(); UIColor.systemGreen.setStroke(); path.lineWidth = 2
            for (i, val) in investData.enumerated() {
                let savings = i < savingsData.count ? savingsData[i] : 0
                let stacked = min(val + savings, maxValue)
                let x = leftPadding + CGFloat(i) * (barWidth + spacing) + barWidth / 2
                let y = tp + gh - CGFloat((stacked - minValue) / totalRange) * gh
                if i == 0 { path.move(to: CGPoint(x: x, y: y)) } else { path.addLine(to: CGPoint(x: x, y: y)) }
            }
            path.stroke()
        }

        // 合計ライン（紫・太線）
        if !totalData.isEmpty {
            let path = UIBezierPath(); UIColor.systemPurple.setStroke(); path.lineWidth = 2.5
            for (i, val) in totalData.enumerated() {
                let x = leftPadding + CGFloat(i) * (barWidth + spacing) + barWidth / 2
                let clampedVal = max(minValue, min(val, maxValue))
                let y = tp + gh - CGFloat((clampedVal - minValue) / totalRange) * gh
                if i == 0 { path.move(to: CGPoint(x: x, y: y)) } else { path.addLine(to: CGPoint(x: x, y: y)) }
            }
            path.stroke()
        }

        // 年齢ラベル
        for (i, label) in labels.enumerated() {
            guard i % 5 == 0 else { continue }
            let x = leftPadding + CGFloat(i) * (barWidth + spacing)
            let attrs: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 9), .foregroundColor: UIColor.label]
            let size = (label as NSString).size(withAttributes: attrs)
            (label as NSString).draw(at: CGPoint(x: x + barWidth/2 - size.width/2, y: tp + gh + 4), withAttributes: attrs)
        }
    }
}

// MARK: - ハンバーガーメニュー
extension InvestmentSimulationViewController {

    func addHamburgerButton() {
        let screenWidth = UIScreen.main.bounds.width
        let titleContainer = UIView(frame: CGRect(x: 0, y: 0, width: screenWidth, height: 40))
        titleContainer.backgroundColor = .systemOrange
        titleContainer.autoresizingMask = [.flexibleWidth]

        let titleLabel = UILabel(frame: CGRect(x: -20, y: 0, width: screenWidth, height: 40))
        titleLabel.text = "投資シミュレーション"
        titleLabel.textColor = .white
        titleLabel.font = UIFont.boldSystemFont(ofSize: 22)
        titleLabel.textAlignment = .center
        titleContainer.addSubview(titleLabel)

        let menuBtn = UIButton(type: .system)
        menuBtn.setImage(UIImage(systemName: "line.3.horizontal"), for: .normal)
        menuBtn.tintColor = .white
        menuBtn.autoresizingMask = [.flexibleLeftMargin]
        menuBtn.frame = CGRect(x: titleContainer.bounds.width - 38, y: 4, width: 32, height: 32)
        menuBtn.addTarget(self, action: #selector(showMenu), for: .touchUpInside)
        titleContainer.addSubview(menuBtn)

        navigationItem.titleView = titleContainer
        navigationItem.rightBarButtonItem = nil
    }

    @objc func showMenu() {
        let alert = UIAlertController(title: nil, message: nil, preferredStyle: .actionSheet)
        alert.addAction(UIAlertAction(title: "キャッシュフロー確認", style: .default) { [weak self] _ in
            self?.showInvestCashFlowTable()
        })
        alert.addAction(UIAlertAction(title: "キャンセル", style: .cancel))
        present(alert, animated: true)
    }

    func showInvestCashFlowTable() {
        let liquid  = InvestmentSimulationViewController.liquidAmount
        let sRate   = InvestmentSimulationViewController.savingsRate / 100.0
        let sAnnual = InvestmentSimulationViewController.savingsAnnual
        let iRate   = InvestmentSimulationViewController.investRate / 100.0
        let iAnnual = InvestmentSimulationViewController.investAnnual
        let vc = InvestCashFlowTableViewController(
            liquidAmount: liquid,
            savingsRate: sRate, savingsAnnual: sAnnual,
            investRate: iRate, investAnnual: iAnnual
        )
        let nav = UINavigationController(rootViewController: vc)
        present(nav, animated: true)
    }
}

// MARK: - InvestCashFlowTableViewController
class InvestCashFlowTableViewController: UIViewController {

    struct InvestRow {
        let age: Int
        let income: Double
        let expense: Double
        let balance: Double
        let totalAsset: Double
        let savings: Double
        let invest: Double
        let isBlack: Bool
    }

    var rows: [InvestRow] = []
    let liquidAmount: Double
    let savingsRate: Double
    let savingsAnnual: Double
    let investRate: Double
    let investAnnual: Double

    let columns = ["年齢", "収入", "支出", "収支", "資産", "貯蓄性", "投資性", "合計"]

    let scrollView: UIScrollView = {
        let sv = UIScrollView()
        sv.translatesAutoresizingMaskIntoConstraints = false
        sv.showsHorizontalScrollIndicator = true
        sv.showsVerticalScrollIndicator = true
        return sv
    }()

    init(liquidAmount: Double, savingsRate: Double, savingsAnnual: Double, investRate: Double, investAnnual: Double) {
        self.liquidAmount = liquidAmount
        self.savingsRate  = savingsRate
        self.savingsAnnual = savingsAnnual
        self.investRate   = investRate
        self.investAnnual  = investAnnual
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "投資キャッシュフロー表"
        view.backgroundColor = .systemBackground
        navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .close, target: self, action: #selector(closeTapped))
        buildData()
        setupUI()
    }

    @objc func closeTapped() { dismiss(animated: true) }

    func buildData() {
        let currentAge = IncomeViewController.loadCurrentAge()
        let endAge = 88
        let incomeEvents = IncomeViewController.loadIncomeEvents()
        let expenseEvents = InputViewController.loadEvents()
        var asset = ForecastViewController.loadCurrentAsset()
        var savingsPool: Double = 0
        var investPool: Double = 0

        for i in 0..<max(endAge - currentAge, 1) {
            let age = currentAge + i
            var income = IncomeViewController.yearlyIncomeAt(age: age)
            for event in incomeEvents {
                switch event.type {
                case .lumpSum:   if event.age == age { income += event.amount }
                case .recurring: if age >= event.age && age <= event.endAge { income += event.amount }
                }
            }
            var expense = InputViewController.totalMonthlyExpenseAt(age: age) * 12
            expense += InputViewController.yearlyEducationExpense(atParentAge: age)
            for event in expenseEvents {
                let start = event.startAge > 0 ? event.startAge : currentAge
                if age >= start && event.years > 0 && (age - start) % event.years == 0 { expense += event.amount }
            }
            let balance = income - expense
            asset += balance

            let sStart = Int(InvestmentSimulationViewController.savingsStartAge)
            let sEnd   = Int(InvestmentSimulationViewController.savingsEndAge)
            let iStart = Int(InvestmentSimulationViewController.investStartAge)
            let iEnd   = Int(InvestmentSimulationViewController.investEndAge)
            let inSavingsRange = (sStart == 0 || age >= sStart) && (sEnd == 0 || age <= sEnd)
            let inInvestRange  = (iStart == 0 || age >= iStart) && (iEnd == 0 || age <= iEnd)

            if inSavingsRange { asset -= savingsAnnual; savingsPool = savingsPool * (1 + savingsRate) + savingsAnnual }
            else               { savingsPool = savingsPool * (1 + savingsRate) }
            if inInvestRange  { asset -= investAnnual;  investPool  = investPool  * (1 + investRate)  + investAnnual }
            else               { investPool  = investPool  * (1 + investRate) }

            // 取り崩し
            let sWdAmount = InvestmentSimulationViewController.savingsWithdraw
            let sWdStart  = Int(InvestmentSimulationViewController.savingsWdStart)
            let sWdEnd    = Int(InvestmentSimulationViewController.savingsWdEnd)
            let iWdAmount = InvestmentSimulationViewController.investWithdraw
            let iWdStart  = Int(InvestmentSimulationViewController.investWdStart)
            let iWdEnd    = Int(InvestmentSimulationViewController.investWdEnd)
            let inSWd = sWdAmount > 0 && (sWdStart == 0 || age >= sWdStart) && (sWdEnd == 0 || age <= sWdEnd)
            let inIWd = iWdAmount > 0 && (iWdStart == 0 || age >= iWdStart) && (iWdEnd == 0 || age <= iWdEnd)
            if inSWd { let a = min(sWdAmount, savingsPool); savingsPool -= a; asset += a }
            if inIWd { let a = min(iWdAmount, investPool);  investPool  -= a; asset += a }

            let isBlack = balance >= 0

            rows.append(InvestRow(age: age, income: income, expense: expense, balance: balance,
                                  totalAsset: asset, savings: savingsPool, invest: investPool, isBlack: isBlack))
        }
    }

    func setupUI() {
        let rowHeight: CGFloat = 44
        let screenWidth = UIScreen.main.bounds.width
        let colWidth = floor(screenWidth / CGFloat(columns.count))
        let totalWidth = colWidth * CGFloat(columns.count)

        // ヘッダー
        let header = UIView()
        header.translatesAutoresizingMaskIntoConstraints = false
        header.backgroundColor = .systemGray5
        view.addSubview(header)
        view.addSubview(scrollView)

        for (i, col) in columns.enumerated() {
            let lbl = UILabel(frame: CGRect(x: CGFloat(i) * colWidth, y: 0, width: colWidth, height: rowHeight))
            lbl.text = col
            lbl.font = UIFont.boldSystemFont(ofSize: 10)
            lbl.textAlignment = .center
            // 貯蓄・投資列は色付き
            if i == 5 { lbl.textColor = .systemOrange }
            if i == 6 { lbl.textColor = .systemGreen }
            if i == 7 { lbl.textColor = .systemPurple }
            header.addSubview(lbl)
            if i < columns.count - 1 {
                let line = UIView(frame: CGRect(x: CGFloat(i + 1) * colWidth - 0.5, y: 4, width: 0.5, height: rowHeight - 8))
                line.backgroundColor = .systemGray3; header.addSubview(line)
            }
        }

        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            header.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            header.widthAnchor.constraint(equalToConstant: totalWidth),
            header.heightAnchor.constraint(equalToConstant: rowHeight),
            scrollView.topAnchor.constraint(equalTo: header.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
        ])

        let totalHeight = CGFloat(rows.count) * rowHeight
        scrollView.contentSize = CGSize(width: totalWidth, height: totalHeight)
        scrollView.contentInset = UIEdgeInsets(top: 0, left: max(0, (screenWidth - totalWidth) / 2),
                                               bottom: 0, right: max(0, (screenWidth - totalWidth) / 2))

        for (rowIdx, row) in rows.enumerated() {
            let y = CGFloat(rowIdx) * rowHeight
            let bg = UIView(frame: CGRect(x: 0, y: y, width: totalWidth, height: rowHeight))
            bg.backgroundColor = rowIdx % 2 == 0 ? .systemBackground : .secondarySystemBackground
            // 流動性を下回る場合は赤背景（優先）
            if row.totalAsset < liquidAmount {
                bg.backgroundColor = UIColor.systemRed.withAlphaComponent(0.12)
            } else if !row.isBlack {
                bg.backgroundColor = UIColor.systemOrange.withAlphaComponent(0.07)
            }
            scrollView.addSubview(bg)

            let fmt = NumberFormatter(); fmt.numberStyle = .decimal
            let f = { (v: Double) -> String in "\(fmt.string(from: NSNumber(value: Int(v / 10000))) ?? "-")万" }
            let values = [
                "\(row.age)歳",
                f(row.income),
                f(row.expense),
                (row.balance >= 0 ? "+" : "") + f(row.balance),
                f(row.totalAsset),
                f(row.savings),
                f(row.invest),
                f(row.totalAsset + row.savings + row.invest),
            ]

            for (colIdx, val) in values.enumerated() {
                let lbl = UILabel(frame: CGRect(x: CGFloat(colIdx) * colWidth + 2, y: 0, width: colWidth - 4, height: rowHeight))
                lbl.text = val
                lbl.font = UIFont.systemFont(ofSize: 10)
                lbl.textAlignment = colIdx == 0 ? .center : .right
                lbl.adjustsFontSizeToFitWidth = true
                lbl.minimumScaleFactor = 0.7
                if colIdx == 0 { lbl.font = UIFont.boldSystemFont(ofSize: 10) }
                if colIdx == 3 { lbl.textColor = row.balance >= 0 ? .systemBlue : .systemRed }
                if colIdx == 4 { lbl.textColor = row.totalAsset < liquidAmount ? .systemRed : (row.totalAsset >= 0 ? .label : .systemRed) }
                if colIdx == 5 { lbl.textColor = .systemOrange }
                if colIdx == 6 { lbl.textColor = .systemGreen }
                if colIdx == 7 { lbl.textColor = .systemPurple; lbl.font = UIFont.boldSystemFont(ofSize: 10) }
                bg.addSubview(lbl)
                if colIdx < values.count - 1 {
                    let line = UIView(frame: CGRect(x: CGFloat(colIdx + 1) * colWidth - 0.5, y: 4, width: 0.5, height: rowHeight - 8))
                    line.backgroundColor = .systemGray5; bg.addSubview(line)
                }
            }
            let bottomLine = UIView(frame: CGRect(x: 0, y: rowHeight - 0.5, width: totalWidth, height: 0.5))
            bottomLine.backgroundColor = .systemGray5; bg.addSubview(bottomLine)
        }
    }
}
