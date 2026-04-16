
import UIKit

class ForecastViewController: UIViewController {

    let summaryLabel: UILabel = {
        let label = UILabel()
        label.textAlignment = .center
        label.font = UIFont.boldSystemFont(ofSize: 19)
        label.numberOfLines = 3
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    let yAxisView: ForecastYAxisView = {
        let v = ForecastYAxisView()
        v.translatesAutoresizingMaskIntoConstraints = false
        v.backgroundColor = .systemBackground
        return v
    }()

    let scrollView: UIScrollView = {
        let sv = UIScrollView()
        sv.translatesAutoresizingMaskIntoConstraints = false
        sv.showsHorizontalScrollIndicator = true
        return sv
    }()

    let chartView: ForecastChartView = {
        let v = ForecastChartView()
        return v
    }()

    let yAxisWidth: CGFloat = 55
    var baseBarWidth: CGFloat = 16

    // ✅ クロスヘア
    let crosshairLine = UIView()
    let infoPopup = UILabel()

    static func saveCurrentAsset(_ amount: Double) {
        UserDefaults.standard.set(amount, forKey: "current_asset")
    }

    static func loadCurrentAsset() -> Double {
        return UserDefaults.standard.double(forKey: "current_asset")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        // ✅ タイトルとハンバーガーを一体化
        let screenWidth = UIScreen.main.bounds.width
        let titleContainer = UIView(frame: CGRect(x: 0, y: 0, width: screenWidth, height: 40))
        titleContainer.backgroundColor = .systemOrange

        let titleLabel = UILabel(frame: CGRect(x: -20, y: 0, width: screenWidth, height: 40))
        
        
        titleLabel.text = "資産推移予測"
        titleLabel.textColor = .white
        titleLabel.font = UIFont.boldSystemFont(ofSize: 24)
        titleLabel.textAlignment = .center
        titleContainer.addSubview(titleLabel)
        titleContainer.autoresizingMask = [.flexibleWidth]

        let menuBtn = UIButton(type: .system)
        menuBtn.setImage(UIImage(systemName: "line.3.horizontal"), for: .normal)
        menuBtn.tintColor = .white
        menuBtn.autoresizingMask = [.flexibleLeftMargin]
        menuBtn.frame = CGRect(x: titleContainer.bounds.width - 38, y: 4, width: 32, height: 32)
        menuBtn.addTarget(self, action: #selector(showMenu), for: .touchUpInside)
        titleContainer.addSubview(menuBtn)

        navigationItem.titleView = titleContainer
        navigationItem.rightBarButtonItem = nil

        view.addSubview(summaryLabel)
        view.addSubview(yAxisView)
        view.addSubview(scrollView)
        scrollView.addSubview(chartView)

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

        let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        pan.maximumNumberOfTouches = 1
        pan.delegate = self
        view.addGestureRecognizer(pan)

        setupCrosshair()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        updateChart()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateChart()
    }

    @objc func showMenu() {
        let alert = UIAlertController(title: nil, message: nil, preferredStyle: .actionSheet)
        alert.addAction(UIAlertAction(title: "キャッシュフロー確認", style: .default) { [weak self] _ in
            self?.showCashFlowTable()
        })
        alert.addAction(UIAlertAction(title: "キャンセル", style: .cancel))
        present(alert, animated: true)
    }

    func showCashFlowTable() {
        let vc = CashFlowTableViewController()
        let nav = UINavigationController(rootViewController: vc)
        present(nav, animated: true)
    }

    @objc func handlePan(_ gesture: UIPanGestureRecognizer) {
        if gesture.state == .began { baseBarWidth = chartView.barWidth }
        if gesture.state == .changed {
            let translation = gesture.translation(in: view)
            let scale = 1.0 - translation.y / 150.0
            let newWidth = max(1, min(80, baseBarWidth * scale))
            let currentAge = IncomeViewController.loadCurrentAge()
            let years = max(88 - currentAge, 1)
            let spacing: CGFloat = 4
            let leftPadding: CGFloat = 10
            let graphWidth = leftPadding + CGFloat(years) * (newWidth + spacing) - spacing
            let graphHeight = scrollView.bounds.height
            let totalWidth = max(graphWidth, scrollView.bounds.width)
            chartView.barWidth = newWidth
            chartView.frame = CGRect(x: 0, y: 0, width: totalWidth, height: graphHeight)
            scrollView.contentSize = CGSize(width: totalWidth, height: graphHeight)
            if graphWidth <= scrollView.bounds.width {
                scrollView.contentOffset = .zero
            }
            chartView.setNeedsDisplay()
            chartView.animateLine(animated: false)
        }
    }

    func updateChart() {
        let availableWidth = scrollView.bounds.width
        guard availableWidth > 0 else { return }

        let currentAge = IncomeViewController.loadCurrentAge()
        let endAge = 88
        let years = max(endAge - currentAge, 1)

        let incomeEvents = IncomeViewController.loadIncomeEvents()
        let expenseEvents = InputViewController.loadEvents()

        var assetData: [Double] = []
        var balanceData: [Double] = []
        var labels: [String] = []

        var asset = ForecastViewController.loadCurrentAsset()

        for i in 0..<years {
            let age = currentAge + i
            labels.append("\(age)歳")

            var income = IncomeViewController.yearlyIncomeAt(age: age)
            for event in incomeEvents {
                switch event.type {
                case .lumpSum:
                    if event.age == age { income += event.amount }
                case .recurring:
                    if age >= event.age && age <= event.endAge { income += event.amount }
                }
            }

            var expense = InputViewController.totalMonthlyExpenseAt(age: age) * 12
            for event in expenseEvents {
                let start = event.startAge > 0 ? event.startAge : currentAge
                if age >= start && event.years > 0 && (age - start) % event.years == 0 {
                    expense += event.amount
                }
            }
            expense += InputViewController.yearlyEducationExpense(atParentAge: age)

            let balance = income - expense
            asset += balance

            balanceData.append(balance)
            assetData.append(asset)
        }

        let finalAsset = assetData.last ?? 0
        let zeroAge = assetData.enumerated().first(where: { $0.element <= 0 })

        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        let finalAssetStr = formatter.string(from: NSNumber(value: Int(finalAsset / 10000))) ?? "\(Int(finalAsset / 10000))"
        var summaryText = "88歳時の資産：¥\(finalAssetStr)万円"
        if let zero = zeroAge {
            summaryText += "\n⚠️ \(currentAge + zero.offset)歳で資産がなくなります"
        } else {
            summaryText += "\n✓ 88歳まで資産が残ります"
        }

        summaryLabel.text = summaryText
        summaryLabel.textColor = finalAsset >= 0 ? .systemBlue : .systemRed

        let spacing: CGFloat = 4
        let leftPadding: CGFloat = 10
        let barWidth: CGFloat = max(1, (availableWidth - leftPadding - spacing * CGFloat(years - 1)) / CGFloat(years))
        let graphWidth = leftPadding + CGFloat(years) * (barWidth + spacing) - spacing
        let graphHeight: CGFloat = scrollView.bounds.height > 0 ? scrollView.bounds.height : 400

        let maxAsset = assetData.max() ?? 0
        let minAsset = assetData.min() ?? 0
        let maxBalance = balanceData.max() ?? 0
        let minBalance = balanceData.min() ?? 0

        let rawMax = max(maxAsset, maxBalance, 1)
        let rawMin = min(minAsset, minBalance, 0)

        // ✅ 500万単位で切り上げ・切り下げ
        let step: Double = 5_000_000
        let niceMax = ceil(rawMax / step) * step
        let niceMin = rawMin < 0 ? floor(rawMin / step) * step : 0

        yAxisView.maxValue = niceMax
        yAxisView.minValue = niceMin
        yAxisView.graphHeight = graphHeight
        yAxisView.setNeedsDisplay()

        chartView.frame = CGRect(x: 0, y: 0, width: max(graphWidth, availableWidth), height: graphHeight)
        scrollView.contentSize = CGSize(width: max(graphWidth, availableWidth), height: graphHeight)

        chartView.assetData = assetData
        chartView.balanceData = balanceData
        chartView.labels = labels
        chartView.barWidth = barWidth
        chartView.spacing = spacing
        chartView.leftPadding = leftPadding
        chartView.maxValue = niceMax
        chartView.minValue = niceMin
        chartView.setNeedsDisplay()
        DispatchQueue.main.async { self.chartView.animateLine() }

        baseBarWidth = barWidth

        // クロスヘア再配置
        scrollView.bringSubviewToFront(crosshairLine)
        scrollView.bringSubviewToFront(infoPopup)
    }

    // MARK: - クロスヘアセットアップ
    func setupCrosshair() {
        crosshairLine.backgroundColor = UIColor.label.withAlphaComponent(0.5)
        crosshairLine.alpha = 0
        scrollView.addSubview(crosshairLine)

        infoPopup.backgroundColor = UIColor.label.withAlphaComponent(0.85)
        infoPopup.textColor = .systemBackground
        infoPopup.font = UIFont.boldSystemFont(ofSize: 12)
        infoPopup.layer.cornerRadius = 8
        infoPopup.clipsToBounds = true
        infoPopup.textAlignment = .center
        infoPopup.numberOfLines = 0
        infoPopup.alpha = 0
        scrollView.addSubview(infoPopup)

        let lp = UILongPressGestureRecognizer(target: self, action: #selector(handleCrosshair(_:)))
        lp.minimumPressDuration = 0.2
        chartView.addGestureRecognizer(lp)
    }

    @objc func handleCrosshair(_ gesture: UILongPressGestureRecognizer) {
        let touchX = gesture.location(in: chartView).x
        let lp = chartView.leftPadding
        let bw = chartView.barWidth
        let sp = chartView.spacing
        let count = chartView.assetData.count
        guard count > 0 else { return }

        let index = max(0, min(count - 1, Int((touchX - lp) / (bw + sp))))
        let asset = chartView.assetData[index]
        let label = chartView.labels[index]

        switch gesture.state {
        case .began, .changed:
            scrollView.isScrollEnabled = false
            let fmt = NumberFormatter()
            fmt.numberStyle = .decimal
            let assetStr = fmt.string(from: NSNumber(value: Int(asset / 10000))) ?? "\(Int(asset / 10000))"
            let sign = asset >= 0 ? "" : "-"
            let text = "\(label)\n累計資産\n\(sign)¥\(assetStr)万"

            let x = lp + CGFloat(index) * (bw + sp) + bw / 2
            let gh = chartView.frame.height

            crosshairLine.frame = CGRect(x: x - 0.5, y: 0, width: 1, height: gh)
            crosshairLine.alpha = 1

            infoPopup.text = text
            let pw: CGFloat = 110
            let ph: CGFloat = 58
            var popX = x + 14
            if popX + pw > chartView.frame.width { popX = x - pw - 14 }
            infoPopup.frame = CGRect(x: popX, y: gh * 0.1, width: pw, height: ph)
            infoPopup.alpha = 1

        case .ended, .cancelled, .failed:
            scrollView.isScrollEnabled = true
            UIView.animate(withDuration: 0.25) {
                self.crosshairLine.alpha = 0
                self.infoPopup.alpha = 0
            }
        default: break
        }
    }
}

// MARK: - UIGestureRecognizerDelegate
extension ForecastViewController: UIGestureRecognizerDelegate {

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                           shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
        return true
    }

    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let pan = gestureRecognizer as? UIPanGestureRecognizer else { return true }
        let velocity = pan.velocity(in: view)
        return abs(velocity.y) > abs(velocity.x)
    }
}

// MARK: - ForecastYAxisView
class ForecastYAxisView: UIView {

    var maxValue: Double = 1
    var minValue: Double = 0
    var graphHeight: CGFloat = 400

    override func draw(_ rect: CGRect) {
        UIColor.systemBackground.setFill()
        UIBezierPath(rect: rect).fill()

        let topPadding: CGFloat = 20
        let bottomPadding: CGFloat = 30
        let drawHeight = graphHeight - topPadding - bottomPadding
        let totalRange = maxValue - minValue

        // ✅ 500万単位で目盛り
        let step: Double = 5_000_000
        let totalSteps = max(1, Int(totalRange / step))
        for i in 0...totalSteps {
            let value = maxValue - step * Double(i)
            let ratio = (maxValue - value) / totalRange
            let y = topPadding + drawHeight * CGFloat(ratio)

            let labelText = value >= 0
                ? "¥\(Int(value / 10000))万"
                : "-¥\(Int(abs(value) / 10000))万"

            let color: UIColor = value < 0 ? .systemRed : .secondaryLabel
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 9),
                .foregroundColor: color
            ]
            let size = (labelText as NSString).size(withAttributes: attrs)
            (labelText as NSString).draw(
                at: CGPoint(x: rect.width - size.width - 2, y: y - 6),
                withAttributes: attrs
            )
        }
    }
}

// MARK: - ForecastChartView
class ForecastChartView: UIView {

    var assetData: [Double] = []
    var balanceData: [Double] = []
    var labels: [String] = []
    var barWidth: CGFloat = 16
    var spacing: CGFloat = 4
    var leftPadding: CGFloat = 10
    var maxValue: Double = 1
    var minValue: Double = 0

    private var animLayers: [CALayer] = []

    // グリッド線・ゼロライン・ラベルのみ描画
    override func draw(_ rect: CGRect) {
        guard !assetData.isEmpty else { return }
        UIColor.systemBackground.setFill()
        UIBezierPath(rect: rect).fill()

        let topPadding: CGFloat = 20
        let bottomPadding: CGFloat = 30
        let graphHeight = rect.height - topPadding - bottomPadding
        let totalRange = maxValue - minValue
        let zeroRatio = CGFloat(maxValue / totalRange)
        let zeroY = topPadding + graphHeight * zeroRatio

        let step: Double = 5_000_000
        let totalSteps = max(1, Int(totalRange / step))
        for i in 0...totalSteps {
            let value = maxValue - step * Double(i)
            let ratio = (maxValue - value) / totalRange
            let y = topPadding + graphHeight * CGFloat(ratio)
            let gridPath = UIBezierPath()
            UIColor.systemGray5.setStroke()
            gridPath.lineWidth = 0.5
            gridPath.move(to: CGPoint(x: 0, y: y))
            gridPath.addLine(to: CGPoint(x: rect.width, y: y))
            gridPath.stroke()
        }

        let zeroPath = UIBezierPath()
        UIColor.systemGray3.setStroke()
        zeroPath.lineWidth = 1
        zeroPath.move(to: CGPoint(x: 0, y: zeroY))
        zeroPath.addLine(to: CGPoint(x: rect.width, y: zeroY))
        zeroPath.stroke()

        for (i, label) in labels.enumerated() {
            guard i % 5 == 0 else { continue }
            let x = leftPadding + CGFloat(i) * (barWidth + spacing)
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 9),
                .foregroundColor: UIColor.label
            ]
            let labelSize = (label as NSString).size(withAttributes: attrs)
            let centerX = x + barWidth / 2
            (label as NSString).draw(
                at: CGPoint(x: centerX - labelSize.width/2, y: topPadding + graphHeight + 4),
                withAttributes: attrs)
        }
    }

    func animateLine(animated: Bool = true) {
        animLayers.forEach { $0.removeFromSuperlayer() }
        animLayers.removeAll()
        guard assetData.count > 1 else { return }

        let topPadding: CGFloat = 20
        let bottomPadding: CGFloat = 30
        let graphHeight = bounds.height - topPadding - bottomPadding
        let totalRange = maxValue - minValue
        let now = CACurrentMediaTime()
        let totalDuration = animated ? Double(assetData.count - 1) * 0.0225 + 0.3 : 0.0

        // 全点のCGPointを計算
        let points: [CGPoint] = assetData.enumerated().map { i, asset in
            let x = leftPadding + CGFloat(i) * (barWidth + spacing) + barWidth / 2
            let y = topPadding + graphHeight * CGFloat((maxValue - asset) / totalRange)
            return CGPoint(x: x, y: y)
        }

        // 青/赤区間ごとにCAShapeLayerを分けてアニメーション
        func addSegmentLayer(from: Int, to: Int, color: UIColor) {
            guard from < to else { return }
            let path = UIBezierPath()
            path.move(to: points[from])
            for i in (from + 1)...to { path.addLine(to: points[i]) }
            let sl = CAShapeLayer()
            sl.path        = path.cgPath
            sl.strokeColor = color.cgColor
            sl.fillColor   = UIColor.clear.cgColor
            sl.lineWidth   = 2
            sl.strokeEnd   = animated ? 0 : 1
            layer.addSublayer(sl)
            animLayers.append(sl)

            if animated {
                let startRatio = Double(from) / Double(assetData.count - 1)
                let endRatio   = Double(to)   / Double(assetData.count - 1)
                let anim = CABasicAnimation(keyPath: "strokeEnd")
                anim.fromValue = 0; anim.toValue = 1
                anim.duration  = (endRatio - startRatio) * totalDuration + 0.05
                anim.beginTime = now + startRatio * totalDuration
                anim.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                anim.fillMode = .backwards
                sl.strokeEnd = 1
                sl.add(anim, forKey: "strokeEnd")
            }
        }

        var segStart = 0
        var currentNeg = assetData[0] < 0
        for i in 1..<assetData.count {
            let isNeg = assetData[i] < 0
            if isNeg != currentNeg {
                addSegmentLayer(from: segStart, to: i,
                                color: currentNeg ? .systemRed : .systemBlue)
                segStart = i; currentNeg = isNeg
            }
        }
        addSegmentLayer(from: segStart, to: assetData.count - 1,
                        color: currentNeg ? .systemRed : .systemBlue)

        // ドット：線の進行に合わせて出現
        for (i, pt) in points.enumerated() {
            let dotLayer = CAShapeLayer()
            dotLayer.path      = UIBezierPath(arcCenter: .zero, radius: 3,
                                              startAngle: 0, endAngle: .pi*2, clockwise: true).cgPath
            dotLayer.fillColor = (assetData[i] < 0 ? UIColor.systemRed : .systemBlue).cgColor
            dotLayer.position  = pt
            dotLayer.opacity   = animated ? 0 : 1
            layer.addSublayer(dotLayer)
            animLayers.append(dotLayer)

            if animated {
                let ratio   = Double(i) / Double(max(assetData.count - 1, 1))
                let dotAnim = CABasicAnimation(keyPath: "opacity")
                dotAnim.fromValue = 0; dotAnim.toValue = 1
                dotAnim.duration  = 0.12
                dotAnim.beginTime = now + ratio * totalDuration
                dotAnim.fillMode  = .backwards
                dotLayer.opacity  = 1
                dotLayer.add(dotAnim, forKey: "appear")
            }
        }
    }
}

// MARK: - CashFlowTableViewController
class CashFlowTableViewController: UIViewController {

    struct CashFlowRow {
        let age: Int
        let income: Double
        let expense: Double
        let education: Double
        let event: Double
        let balance: Double
        let totalAsset: Double
    }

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
        title = "キャッシュフロー表"
        view.backgroundColor = .systemBackground
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .close, target: self, action: #selector(closeTapped)
        )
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

        for i in 0..<max(endAge - currentAge, 1) {
            let age = currentAge + i

            var income = IncomeViewController.yearlyIncomeAt(age: age)
            for event in incomeEvents {
                switch event.type {
                case .lumpSum:
                    if event.age == age { income += event.amount }
                case .recurring:
                    if age >= event.age && age <= event.endAge { income += event.amount }
                }
            }

            let education = InputViewController.yearlyEducationExpense(atParentAge: age)

            var eventExpense: Double = 0
            for event in expenseEvents {
                let start = event.startAge > 0 ? event.startAge : currentAge
                if age >= start && event.years > 0 && (age - start) % event.years == 0 {
                    eventExpense += event.amount
                }
            }

            let monthlyExpense = InputViewController.totalMonthlyExpenseAt(age: age)
            let expense = monthlyExpense * 12 + education + eventExpense
            let balance = income - expense
            asset += balance

            rows.append(CashFlowRow(
                age: age, income: income, expense: monthlyExpense * 12,
                education: education, event: eventExpense,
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
        scrollView.contentInset = UIEdgeInsets(
            top: 0, left: max(0, (screenWidth - totalWidth) / 2),
            bottom: 0, right: max(0, (screenWidth - totalWidth) / 2)
        )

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
                row.event > 0 ? "¥\(Int(row.event / 10000))万" : "-",
                "¥\(Int(row.balance / 10000))万",
                "¥\(Int(row.totalAsset / 10000))万",
            ]

            for (colIdx, val) in values.enumerated() {
                if colIdx == 0 {
                    // ✅ 年齢列はタップ可能なボタンに
                    let btn = UIButton(type: .system)
                    btn.frame = CGRect(x: 0, y: 0, width: colWidth, height: rowHeight)
                    btn.setTitle(val, for: .normal)
                    btn.titleLabel?.font = UIFont.boldSystemFont(ofSize: 11)
                    btn.setTitleColor(.systemBlue, for: .normal)
                    btn.tag = row.age
                    btn.addTarget(self, action: #selector(ageTapped(_:)), for: .touchUpInside)
                    bg.addSubview(btn)
                } else {
                    let label = UILabel(frame: CGRect(x: CGFloat(colIdx) * colWidth + 2, y: 0, width: colWidth - 4, height: rowHeight))
                    label.text = val
                    label.font = UIFont.systemFont(ofSize: 11)
                    label.textAlignment = .right
                    label.adjustsFontSizeToFitWidth = true
                    label.minimumScaleFactor = 0.7
                    if colIdx == 5 {
                        label.textColor = row.balance >= 0 ? .systemBlue : .systemRed
                    } else if colIdx == 6 {
                        label.textColor = row.totalAsset >= 0 ? .label : .systemRed
                    }
                    bg.addSubview(label)
                }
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

    // MARK: - 家族年齢ポップアップ
    @objc func ageTapped(_ sender: UIButton) {
        let age = sender.tag
        let currentAge = IncomeViewController.loadCurrentAge()
        let diff = age - currentAge
        let spouse = IncomeViewController.loadSpouseSettings()
        let kids = InputViewController.loadChildren()

        var lines: [String] = ["本人：\(age)歳"]

        if spouse.monthlyIncome > 0 || spouse.currentAge > 0 {
            let spouseAge = spouse.currentAge + diff
            lines.append("配偶者：\(spouseAge)歳")
        }

        for kid in kids {
            let kidAge = kid.currentAge + diff
            if kidAge >= 0 {
                lines.append("\(kid.name)：\(kidAge)歳")
            }
        }

        let alert = UIAlertController(
            title: "\(age)歳時の家族年齢",
            message: lines.joined(separator: "\n"),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}
