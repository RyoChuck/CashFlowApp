import UIKit

class GuideChatViewController: UIViewController {

    // MARK: - プロパティ
    let sectionTitle: String
    let contextSummary: String

    var messages: [(role: String, text: String)] = []

    // MARK: - UI
    let tableView: UITableView = {
        let tv = UITableView(frame: .zero, style: .plain)
        tv.separatorStyle = .none
        tv.backgroundColor = .systemGroupedBackground
        tv.translatesAutoresizingMaskIntoConstraints = false
        return tv
    }()

    let inputContainer: UIView = {
        let v = UIView()
        v.backgroundColor = .systemBackground
        v.layer.shadowColor = UIColor.black.cgColor
        v.layer.shadowOpacity = 0.1
        v.layer.shadowOffset = CGSize(width: 0, height: -2)
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()

    let inputField: UITextField = {
        let tf = UITextField()
        tf.placeholder = "質問を入力..."
        tf.borderStyle = .roundedRect
        tf.backgroundColor = .secondarySystemGroupedBackground
        tf.font = UIFont.systemFont(ofSize: 15)
        tf.translatesAutoresizingMaskIntoConstraints = false
        return tf
    }()

    let sendButton: UIButton = {
        let btn = UIButton(type: .system)
        btn.setTitle("送信", for: .normal)
        btn.titleLabel?.font = UIFont.boldSystemFont(ofSize: 15)
        btn.backgroundColor = .systemOrange
        btn.setTitleColor(.white, for: .normal)
        btn.layer.cornerRadius = 8
        btn.translatesAutoresizingMaskIntoConstraints = false
        return btn
    }()

    var inputContainerBottomConstraint: NSLayoutConstraint!
    var isLoading = false

    // MARK: - 初期化
    init(sectionTitle: String, contextSummary: String) {
        self.sectionTitle = sectionTitle
        self.contextSummary = contextSummary
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    // MARK: - ライフサイクル
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "\(sectionTitle)の相談"
        view.backgroundColor = .systemGroupedBackground
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            title: "閉じる", style: .plain, target: self, action: #selector(closeTapped)
        )

        setupUI()
        setupKeyboard()

        // 最初のシステムメッセージ
        let intro = "こんにちは！\(sectionTitle)について何でもご相談ください。\n\nあなたのデータ：\n\(contextSummary)"
        messages.append((role: "assistant", text: intro))
        tableView.reloadData()
    }

    // MARK: - UI構築
    func setupUI() {
        view.addSubview(tableView)
        view.addSubview(inputContainer)
        inputContainer.addSubview(inputField)
        inputContainer.addSubview(sendButton)

        inputContainerBottomConstraint = inputContainer.bottomAnchor.constraint(
            equalTo: view.safeAreaLayoutGuide.bottomAnchor
        )

        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: inputContainer.topAnchor),

            inputContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            inputContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            inputContainer.heightAnchor.constraint(equalToConstant: 64),
            inputContainerBottomConstraint,

            inputField.leadingAnchor.constraint(equalTo: inputContainer.leadingAnchor, constant: 12),
            inputField.centerYAnchor.constraint(equalTo: inputContainer.centerYAnchor),
            inputField.trailingAnchor.constraint(equalTo: sendButton.leadingAnchor, constant: -8),

            sendButton.trailingAnchor.constraint(equalTo: inputContainer.trailingAnchor, constant: -12),
            sendButton.centerYAnchor.constraint(equalTo: inputContainer.centerYAnchor),
            sendButton.widthAnchor.constraint(equalToConstant: 60),
            sendButton.heightAnchor.constraint(equalToConstant: 36),
        ])

        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(ChatBubbleCell.self, forCellReuseIdentifier: "ChatBubbleCell")

        sendButton.addTarget(self, action: #selector(sendTapped), for: .touchUpInside)
    }

    // MARK: - キーボード
    func setupKeyboard() {
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillShow(_:)),
            name: UIResponder.keyboardWillShowNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillHide(_:)),
            name: UIResponder.keyboardWillHideNotification, object: nil)
    }

    @objc func keyboardWillShow(_ notification: Notification) {
        guard let frame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
        let inset = frame.height - view.safeAreaInsets.bottom
        inputContainerBottomConstraint.constant = -inset
        UIView.animate(withDuration: 0.3) { self.view.layoutIfNeeded() }
        scrollToBottom()
    }

    @objc func keyboardWillHide(_ notification: Notification) {
        inputContainerBottomConstraint.constant = 0
        UIView.animate(withDuration: 0.3) { self.view.layoutIfNeeded() }
    }

    // MARK: - アクション
    @objc func closeTapped() {
        dismiss(animated: true)
    }

    @objc func sendTapped() {
        guard let text = inputField.text, !text.isEmpty, !isLoading else { return }
        inputField.text = ""
        messages.append((role: "user", text: text))
        tableView.reloadData()
        scrollToBottom()
        callClaudeAPI(userMessage: text)
    }

    func scrollToBottom() {
        guard messages.count > 0 else { return }
        let indexPath = IndexPath(row: messages.count - 1, section: 0)
        tableView.scrollToRow(at: indexPath, at: .bottom, animated: true)
    }

    // MARK: - Claude API呼び出し
    func callClaudeAPI(userMessage: String) {
        isLoading = true
        sendButton.isEnabled = false

        // ローディング表示
        messages.append((role: "assistant", text: "⏳ 考え中..."))
        tableView.reloadData()
        scrollToBottom()

        let systemPrompt = """
        あなたはキャッシュフローアプリのAIガイドです。
        ユーザーの家計・収入・支出・年金について、わかりやすく親切にアドバイスしてください。
        回答は簡潔に、具体的な数字があれば積極的に使ってください。
        
        ユーザーの現在のデータ：
        \(contextSummary)
        """

        // 会話履歴（ローディングメッセージを除く）
        let chatMessages = messages.dropLast().map { msg in
            ["role": msg.role == "user" ? "user" : "assistant", "content": msg.text]
        }

        let body: [String: Any] = [
            "model": "claude-sonnet-4-20250514",
            "max_tokens": 1000,
            "system": systemPrompt,
            "messages": chatMessages
        ]

        guard let url = URL(string: "https://api.anthropic.com/v1/messages"),
              let jsonData = try? JSONSerialization.data(withJSONObject: body) else { return }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        // ⚠️ APIキーは後で設定します
        request.setValue("YOUR_API_KEY", forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.httpBody = jsonData

        URLSession.shared.dataTask(with: request) { [weak self] data, _, error in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.isLoading = false
                self.sendButton.isEnabled = true
                self.messages.removeLast() // ローディング削除

                if let data = data,
                   let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let content = json["content"] as? [[String: Any]],
                   let text = content.first?["text"] as? String {
                    self.messages.append((role: "assistant", text: text))
                } else {
                    self.messages.append((role: "assistant", text: "エラーが発生しました。もう一度お試しください。"))
                }
                self.tableView.reloadData()
                self.scrollToBottom()
            }
        }.resume()
    }
}

// MARK: - TableView
extension GuideChatViewController: UITableViewDelegate, UITableViewDataSource {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return messages.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "ChatBubbleCell", for: indexPath) as! ChatBubbleCell
        let msg = messages[indexPath.row]
        cell.configure(text: msg.text, isUser: msg.role == "user")
        return cell
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return UITableView.automaticDimension
    }
}

// MARK: - ChatBubbleCell
class ChatBubbleCell: UITableViewCell {

    let bubbleView: UIView = {
        let v = UIView()
        v.layer.cornerRadius = 16
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()

    let messageLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 15)
        label.numberOfLines = 0
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    var leadingConstraint: NSLayoutConstraint!
    var trailingConstraint: NSLayoutConstraint!

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none
        backgroundColor = .clear
        contentView.addSubview(bubbleView)
        bubbleView.addSubview(messageLabel)

        leadingConstraint = bubbleView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16)
        trailingConstraint = bubbleView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16)

        NSLayoutConstraint.activate([
            bubbleView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),
            bubbleView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -6),
            bubbleView.widthAnchor.constraint(lessThanOrEqualToConstant: 280),

            messageLabel.topAnchor.constraint(equalTo: bubbleView.topAnchor, constant: 10),
            messageLabel.bottomAnchor.constraint(equalTo: bubbleView.bottomAnchor, constant: -10),
            messageLabel.leadingAnchor.constraint(equalTo: bubbleView.leadingAnchor, constant: 12),
            messageLabel.trailingAnchor.constraint(equalTo: bubbleView.trailingAnchor, constant: -12),
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    func configure(text: String, isUser: Bool) {
        messageLabel.text = text
        if isUser {
            bubbleView.backgroundColor = .systemOrange
            messageLabel.textColor = .white
            leadingConstraint.isActive = false
            trailingConstraint.isActive = true
        } else {
            bubbleView.backgroundColor = .secondarySystemGroupedBackground
            messageLabel.textColor = .label
            trailingConstraint.isActive = false
            leadingConstraint.isActive = true
        }
    }
}
