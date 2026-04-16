
import UIKit

class GraphViewController: UIViewController {

    let summaryLabel: UILabel = {
        let label = UILabel()
        label.textAlignment = .center
        label.font = UIFont.boldSystemFont(ofSize: 17)
        label.numberOfLines = 2
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    let legendView: UIView = {
        let v = UIView()
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()

    let yAxisView: YAxisView = {
        let v = YAxisView()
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

    let graphView: BarGraphView = {
        let v = BarGraphView()
        return v
    }()

    let yAxisWidth: CGFloat = 50

    static let eventColors: [UIColor] = [
        .systemPink, .systemYellow, .systemTeal,
        .systemOrange, .systemIndigo, .systemMint
    ]

    var currentScale: CGFloat = 1.0
    var baseBarWidth: CGFloat = 16

    // ✅ クロスヘア
    let crosshairLine = UIView()
    let infoPopup = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()

        let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        pan.maximumNumberOfTouches = 1
        pan.delegate = self
        view.addGestureRecognizer(pan)

        setOrangeTitleView("支出収入変化")
        view.backgroundColor = .systemBackground

        view.addSubview(summaryLabel)
        view.addSubview(legendView)
        view.addSubview(yAxisView)
        view.addSubview(scrollView)
        scrollView.addSubview(graphView)

        NSLayoutConstraint.activate([
            summaryLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            summaryLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            summaryLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            legendView.topAnchor.constraint(equalTo: summaryLabel.bottomAnchor, constant: 8),
            legendView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            legendView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            legendView.heightAnchor.constraint(equalToConstant: 60),

            yAxisView.topAnchor.constraint(equalTo: legendView.bottomAnchor, constant: 8),
            yAxisView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            yAxisView.widthAnchor.constraint(equalToConstant: yAxisWidth),
            yAxisView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),

            scrollView.topAnchor.constraint(equalTo: legendView.bottomAnchor, constant: 8),
            scrollView.leadingAnchor.constraint(equalTo: yAxisView.trailingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
        ])

        setupCrosshair()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        updateGraph()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateGraph()
    }

    func updateGraph() {
        let availableWidth = scrollView.bounds.width
        guard availableWidth > 0 else { return }

        let currentAge = IncomeViewController.loadCurrentAge()
        let endAge = 88
        let years = max(endAge - currentAge, 1)

        let monthlyExpense = InputViewController.totalMonthlyExpense()
        let incomeEvents = IncomeViewController.loadIncomeEvents()
        let expenseEvents = InputViewController.loadEvents()
        let ageExpenses = InputViewController.loadAgeExpenses()

        var barData: [[Double]] = []
        var lineData: [Double] = []
        var labels: [String] = []

        for i in 0..<years {
            let age = currentAge + i
            labels.append("\(age)歳")

            let applicable = ageExpenses.filter { $0.age <= age }.sorted { $0.age > $1.age }

            var bars: [Double]
            if let override = applicable.first {
                let overrideYearly = override.monthlyAmount * 12
                bars = [overrideYearly, 0, 0]
            } else {
                bars = [livingYearly(), carYearly(), houseYearly()]
            }

            for event in expenseEvents {
                let start = event.startAge > 0 ? event.startAge : currentAge
                if age >= start && event.years > 0 && (age - start) % event.years == 0 {
                    bars.append(event.amount)
                } else {
                    bars.append(0)
                }
            }

            let educationExpense = InputViewController.yearlyEducationExpense(atParentAge: age)
            bars.append(educationExpense)
            barData.append(bars)

            var income = IncomeViewController.yearlyIncomeAt(age: age)
            for event in incomeEvents {
                switch event.type {
                case .lumpSum:
                    if event.age == age { income += event.amount }
                case .recurring:
                    if age >= event.age && age <= event.endAge { income += event.amount }
                }
            }
            lineData.append(income)
        }

        let income = IncomeViewController.totalMonthlyIncome()
        summaryLabel.text = "月収入：¥\(Int(income).formatted())\n月支出：¥\(Int(monthlyExpense).formatted())"
        summaryLabel.textColor = .systemBlue

        var colors: [UIColor] = [.systemBlue, .systemOrange, .systemGreen]
        for i in 0..<expenseEvents.count {
            colors.append(GraphViewController.eventColors[i % GraphViewController.eventColors.count])
        }
        colors.append(.systemPurple)

        legendView.subviews.forEach { $0.removeFromSuperview() }
        var legendItems: [(String, UIColor)] = [
            ("生活費", .systemBlue),
            ("自動車", .systemOrange),
            ("住宅",   .systemGreen),
        ]
        for (i, event) in expenseEvents.enumerated() {
            legendItems.append((event.name, GraphViewController.eventColors[i % GraphViewController.eventColors.count]))
        }
        legendItems.append(("教育費", .systemPurple))
        legendItems.append(("収入",   .systemRed))
        setupLegend(items: legendItems)

        let spacing: CGFloat = 4
        let leftPadding: CGFloat = 10
        let barWidth: CGFloat = max(1, (availableWidth - leftPadding - spacing * CGFloat(years - 1)) / CGFloat(years))
        let graphWidth = leftPadding + CGFloat(years) * (barWidth + spacing) - spacing
        let graphHeight: CGFloat = scrollView.bounds.height > 0 ? scrollView.bounds.height : 400
        let totalWidth = max(graphWidth, availableWidth)

        let maxBar = barData.map { $0.reduce(0, +) }.max() ?? 1
        let maxLine = lineData.max() ?? 1
        let rawMax = max(maxBar, maxLine)

        // ✅ 500万単位で切り上げ
        let step: Double = 1_000_000
        let niceMax = ceil(rawMax / step) * step

        yAxisView.maxValue = niceMax
        yAxisView.graphHeight = graphHeight
        yAxisView.setNeedsDisplay()

        graphView.frame = CGRect(x: 0, y: 0, width: totalWidth, height: graphHeight)
        scrollView.contentSize = CGSize(width: totalWidth, height: graphHeight)

        graphView.barData = barData
        graphView.lineData = lineData
        graphView.labels = labels
        graphView.barWidth = barWidth
        graphView.spacing = spacing
        graphView.leftPadding = leftPadding
        graphView.maxValue = niceMax
        graphView.colors = colors
        graphView.setNeedsDisplay()
        DispatchQueue.main.async {
            self.graphView.animateBarsAndLine()
        }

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
        graphView.addGestureRecognizer(lp)
    }

    @objc func handleCrosshair(_ gesture: UILongPressGestureRecognizer) {
        let touchX = gesture.location(in: graphView).x
        let lp = graphView.leftPadding
        let bw = graphView.barWidth
        let sp = graphView.spacing
        let count = graphView.barData.count
        guard count > 0 else { return }

        let index = max(0, min(count - 1, Int((touchX - lp) / (bw + sp))))

        switch gesture.state {
        case .began, .changed:
            scrollView.isScrollEnabled = false
            let totalExpense = graphView.barData[index].reduce(0, +)
            let income = index < graphView.lineData.count ? graphView.lineData[index] : 0
            let label = graphView.labels[index]

            let fmt = NumberFormatter()
            fmt.numberStyle = .decimal
            let expStr = fmt.string(from: NSNumber(value: Int(totalExpense / 10000))) ?? "\(Int(totalExpense / 10000))"
            let incStr = fmt.string(from: NSNumber(value: Int(income / 10000))) ?? "\(Int(income / 10000))"
            let text = "\(label)\n収入 ¥\(incStr)万\n支出 ¥\(expStr)万"

            let x = lp + CGFloat(index) * (bw + sp) + bw / 2
            let gh = graphView.frame.height

            crosshairLine.frame = CGRect(x: x - 0.5, y: 0, width: 1, height: gh)
            crosshairLine.alpha = 1

            infoPopup.text = text
            let pw: CGFloat = 110
            let ph: CGFloat = 58
            var popX = x + 14
            if popX + pw > graphView.frame.width { popX = x - pw - 14 }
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

    func livingYearly() -> Double {
        let names = ["食費", "光熱費", "通信費", "雑費", "小遣い", "使途不明金"]
        return names.reduce(0) { $0 + InputViewController.loadExpense(category: $1) } * 12
    }

    func carYearly() -> Double {
        let monthly = ExpenseCategory(name: "ガソリン代",    divider: 1,  group: "自動車関連").monthlyAmount
                    + ExpenseCategory(name: "車検",          divider: 24, group: "自動車関連").monthlyAmount
                    + ExpenseCategory(name: "保険（自動車）", divider: 12, group: "自動車関連").monthlyAmount
                    + ExpenseCategory(name: "自動車税",       divider: 12, group: "自動車関連").monthlyAmount
        return monthly * 12
    }

    func houseYearly() -> Double {
        let monthly = ExpenseCategory(name: "家賃・ローン",        divider: 1,  group: "住宅関連").monthlyAmount
                    + ExpenseCategory(name: "管理費・修繕積立金",   divider: 1,  group: "住宅関連").monthlyAmount
                    + ExpenseCategory(name: "固定資産税",          divider: 12, group: "住宅関連").monthlyAmount
                    + ExpenseCategory(name: "リフォーム代",        divider: 12, group: "住宅関連", isCustomDivider: true).monthlyAmount
        return monthly * 12
    }

    @objc func handlePan(_ gesture: UIPanGestureRecognizer) {
        if gesture.state == .began {
            baseBarWidth = graphView.barWidth
        }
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

            graphView.barWidth = newWidth
            graphView.frame = CGRect(x: 0, y: 0, width: totalWidth, height: graphHeight)
            scrollView.contentSize = CGSize(width: totalWidth, height: graphHeight)

            if graphWidth <= scrollView.bounds.width {
                scrollView.contentOffset = .zero
            }
            graphView.setNeedsDisplay()
            graphView.animateBarsAndLine(animated: false)
        }
    }

    func setupLegend(items: [(String, UIColor)]) {
        let availableWidth = view.bounds.width - 32
        let itemSpacing: CGFloat = 6
        let dotSize: CGFloat = 12
        let textSpacing: CGFloat = 4
        let rowHeight: CGFloat = 22
        let attrs: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 11)]

        var rows: [[(String, UIColor)]] = []
        var currentRow: [(String, UIColor)] = []
        var rowWidth: CGFloat = 0

        for (name, color) in items {
            let isIncome = name == "収入"
            let textWidth = (name as NSString).size(withAttributes: attrs).width
            let iconWidth: CGFloat = isIncome ? 20 : dotSize
            let itemWidth = iconWidth + textSpacing + textWidth + itemSpacing

            if rowWidth + itemWidth > availableWidth && !currentRow.isEmpty {
                rows.append(currentRow)
                currentRow = []
                rowWidth = 0
            }
            currentRow.append((name, color))
            rowWidth += itemWidth
        }
        if !currentRow.isEmpty { rows.append(currentRow) }

        var y: CGFloat = 0
        for row in rows {
            let totalRowWidth = row.reduce(CGFloat(0)) { total, item in
                let isIncome = item.0 == "収入"
                let textWidth = (item.0 as NSString).size(withAttributes: attrs).width
                let iconWidth: CGFloat = isIncome ? 20 : dotSize
                return total + iconWidth + textSpacing + textWidth + itemSpacing
            }
            var x = (availableWidth - totalRowWidth) / 2

            for (name, color) in row {
                let isIncome = name == "収入"
                let textWidth = (name as NSString).size(withAttributes: attrs).width
                let iconWidth: CGFloat = isIncome ? 20 : dotSize

                if isIncome {
                    let iconView = UIView(frame: CGRect(x: x, y: y + 4, width: 20, height: 12))
                    let line = UIView(frame: CGRect(x: 0, y: 5.5, width: 20, height: 1.5))
                    line.backgroundColor = color
                    let dot = UIView(frame: CGRect(x: 4, y: 2, width: 8, height: 8))
                    dot.backgroundColor = color
                    dot.layer.cornerRadius = 4
                    iconView.addSubview(line)
                    iconView.addSubview(dot)
                    legendView.addSubview(iconView)
                } else {
                    let dot = UIView(frame: CGRect(x: x, y: y + 4, width: dotSize, height: dotSize))
                    dot.backgroundColor = color
                    dot.layer.cornerRadius = dotSize / 2
                    legendView.addSubview(dot)
                }

                let label = UILabel(frame: CGRect(x: x + iconWidth + textSpacing, y: y + 1, width: textWidth, height: 18))
                label.text = name
                label.font = UIFont.systemFont(ofSize: 11)
                legendView.addSubview(label)

                x += iconWidth + textSpacing + textWidth + itemSpacing
            }
            y += rowHeight
        }
    }
}

// MARK: - UIGestureRecognizerDelegate
extension GraphViewController: UIGestureRecognizerDelegate {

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

// MARK: - YAxisView
class YAxisView: UIView {

    var maxValue: Double = 1
    var graphHeight: CGFloat = 400

    override func draw(_ rect: CGRect) {
        UIColor.systemBackground.setFill()
        UIBezierPath(rect: rect).fill()

        let topPadding: CGFloat = 20
        let bottomPadding: CGFloat = 30
        let drawHeight = graphHeight - topPadding - bottomPadding

        // ✅ 500万単位で目盛り
        let step: Double = 1_000_000
        let ySteps = max(1, Int(maxValue / step))
        for i in 0...ySteps {
            let value = step * Double(i)
            let ratio = value / maxValue
            let y = topPadding + drawHeight - CGFloat(ratio) * drawHeight
            let labelText = "¥\(Int(value / 10000))万"
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 9),
                .foregroundColor: UIColor.secondaryLabel
            ]
            let size = (labelText as NSString).size(withAttributes: attrs)
            (labelText as NSString).draw(
                at: CGPoint(x: rect.width - size.width - 4, y: y - 6),
                withAttributes: attrs
            )
        }
    }
}

// MARK: - BarGraphView
class BarGraphView: UIView {

    var barData: [[Double]] = []
    var lineData: [Double] = []
    var labels: [String] = []
    var barWidth: CGFloat = 16
    var spacing: CGFloat = 4
    var leftPadding: CGFloat = 10
    var maxValue: Double = 1
    var colors: [UIColor] = [.systemBlue, .systemOrange, .systemGreen, .systemPink]

    private var animLayers: [CALayer] = []

    override func draw(_ rect: CGRect) {
        guard !barData.isEmpty else { return }
        UIColor.systemBackground.setFill()
        UIBezierPath(rect: rect).fill()

        let topPadding: CGFloat = 20
        let bottomPadding: CGFloat = 30
        let graphHeight = rect.height - topPadding - bottomPadding

        let step: Double = 1_000_000
        let ySteps = max(1, Int(maxValue / step))
        for i in 0...ySteps {
            let ratio = Double(i) / Double(ySteps)
            let y = topPadding + graphHeight - CGFloat(ratio) * graphHeight
            let gridPath = UIBezierPath()
            UIColor.systemGray5.setStroke()
            gridPath.lineWidth = 0.5
            gridPath.move(to: CGPoint(x: 0, y: y))
            gridPath.addLine(to: CGPoint(x: rect.width, y: y))
            gridPath.stroke()
        }

        for (i, _) in barData.enumerated() {
            guard i % 5 == 0, i < labels.count else { continue }
            let label = labels[i]
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 9),
                .foregroundColor: UIColor.label
            ]
            let labelSize = (label as NSString).size(withAttributes: attrs)
            let centerX = leftPadding + CGFloat(i) * (barWidth + spacing) + barWidth / 2
            (label as NSString).draw(
                at: CGPoint(x: centerX - labelSize.width / 2, y: topPadding + graphHeight + 4),
                withAttributes: attrs)
        }
    }

    func animateBarsAndLine(animated: Bool = true) {
        animLayers.forEach { $0.removeFromSuperlayer() }
        animLayers.removeAll()
        guard !barData.isEmpty else { return }

        let topPadding: CGFloat = 20
        let bottomPadding: CGFloat = 30
        let graphHeight = bounds.height - topPadding - bottomPadding
        let baseY  = topPadding + graphHeight
        let now    = CACurrentMediaTime()
        let segDur = 0.015  // 1セグメントの伸び時間（速めでテンポよく）

        // ── 棒グラフ：1年が伸び切ったら次の年の生活費から ──
        var colStartTime: Double = 0  // カラムの累積開始時刻

        for (i, bars) in barData.enumerated() {
            let x = leftPadding + CGFloat(i) * (barWidth + spacing)
            var stackY: CGFloat = baseY
            var segIdx = 0

            for (j, value) in bars.enumerated() {
                guard value > 0 else { continue }
                let barH  = CGFloat(value / maxValue) * graphHeight
                let color = j < colors.count ? colors[j] : .systemGray

                let barLayer = CALayer()
                barLayer.backgroundColor = color.cgColor
                barLayer.cornerRadius    = 1
                barLayer.anchorPoint     = CGPoint(x: 0.5, y: 1.0)
                barLayer.bounds          = CGRect(x: 0, y: 0, width: barWidth, height: barH)
                barLayer.position        = CGPoint(x: x + barWidth / 2, y: stackY)
                layer.addSublayer(barLayer)
                animLayers.append(barLayer)

                if animated {
                    // このカラムの開始時刻 + このセグメントの順番
                    let startTime = now + colStartTime + Double(segIdx) * segDur
                    let anim = CABasicAnimation(keyPath: "transform.scale.y")
                    anim.fromValue = 0.001; anim.toValue = 1.0
                    anim.duration  = segDur
                    anim.beginTime = startTime
                    anim.timingFunction = CAMediaTimingFunction(name: .easeOut)
                    anim.fillMode = .backwards
                    barLayer.add(anim, forKey: "grow")
                }
                stackY -= barH
                segIdx += 1
            }
            // このカラムの全セグメントが終わった時刻が次のカラムの開始時刻
            colStartTime += Double(segIdx) * segDur
        }

        guard !lineData.isEmpty else { return }

        // 棒グラフ全体終了時刻 = colStartTime（累積済み）
        let barTotalTime = animated ? colStartTime : 0.0

        // ── 折れ線グラフ：棒完了後に左から ──
        let linePath = UIBezierPath()
        var points: [CGPoint] = []
        for (i, value) in lineData.enumerated() {
            let x = leftPadding + CGFloat(i) * (barWidth + spacing) + barWidth / 2
            let y = topPadding + graphHeight - CGFloat(value / maxValue) * graphHeight
            let pt = CGPoint(x: x, y: y)
            points.append(pt)
            if i == 0 { linePath.move(to: pt) } else { linePath.addLine(to: pt) }
        }

        let lineLayer = CAShapeLayer()
        lineLayer.path        = linePath.cgPath
        lineLayer.strokeColor = UIColor.systemRed.cgColor
        lineLayer.fillColor   = UIColor.clear.cgColor
        lineLayer.lineWidth   = 2
        lineLayer.strokeEnd   = animated ? 0 : 1
        layer.addSublayer(lineLayer)
        animLayers.append(lineLayer)

        if animated {
            let lineDuration = Double(lineData.count) * 0.02 + 0.3
            let lineStart    = now + barTotalTime + 0.15

            let lineAnim = CABasicAnimation(keyPath: "strokeEnd")
            lineAnim.fromValue = 0; lineAnim.toValue = 1
            lineAnim.duration  = lineDuration
            lineAnim.beginTime = lineStart
            lineAnim.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            lineAnim.fillMode = .backwards
            lineLayer.strokeEnd = 1
            lineLayer.add(lineAnim, forKey: "strokeEnd")

            for (i, pt) in points.enumerated() {
                let dotLayer = CAShapeLayer()
                dotLayer.path      = UIBezierPath(arcCenter: .zero, radius: 3,
                                                  startAngle: 0, endAngle: .pi*2, clockwise: true).cgPath
                dotLayer.fillColor = UIColor.systemRed.cgColor
                dotLayer.position  = pt
                dotLayer.opacity   = 0
                layer.addSublayer(dotLayer)
                animLayers.append(dotLayer)

                let ratio   = Double(i) / Double(max(lineData.count - 1, 1))
                let dotAnim = CABasicAnimation(keyPath: "opacity")
                dotAnim.fromValue = 0; dotAnim.toValue = 1
                dotAnim.duration  = 0.12
                dotAnim.beginTime = lineStart + ratio * lineDuration
                dotAnim.fillMode  = .backwards
                dotLayer.opacity  = 1
                dotLayer.add(dotAnim, forKey: "appear")
            }
        } else {
            for pt in points {
                let dotLayer = CAShapeLayer()
                dotLayer.path      = UIBezierPath(arcCenter: .zero, radius: 3,
                                                  startAngle: 0, endAngle: .pi*2, clockwise: true).cgPath
                dotLayer.fillColor = UIColor.systemRed.cgColor
                dotLayer.position  = pt
                layer.addSublayer(dotLayer)
                animLayers.append(dotLayer)
            }
        }
    }
}
