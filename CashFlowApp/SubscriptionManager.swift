import StoreKit

@MainActor
class SubscriptionManager {

    static let shared = SubscriptionManager()

    let productID = "com.EMG.CashFlowApp.guide.monthly"

    var isSubscribed = false

    nonisolated(unsafe) private var updatesTask: Task<Void, Never>?

    init() {
        Task { await checkSubscriptionStatus() }
        updatesTask = Task { await listenForTransactions() }
    }

    // MARK: - 購読状態チェック
    func checkSubscriptionStatus() async {
        isSubscribed = false
        for await result in StoreKit.Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.productID == productID {
                isSubscribed = true
                return
            }
        }
    }

    // MARK: - 購入処理
    func purchase() async throws {
        let products = try await Product.products(for: [productID])
        guard let product = products.first else { return }
        let result = try await product.purchase()
        if case .success(let verification) = result,
           case .verified(let transaction) = verification {
            await transaction.finish()
            isSubscribed = true
        }
    }

    // MARK: - トランザクション監視
    func listenForTransactions() async {
        for await result in StoreKit.Transaction.updates {
            if case .verified(let transaction) = result,
               transaction.productID == productID {
                await transaction.finish()
                await checkSubscriptionStatus()
            }
        }
    }

    deinit {
        updatesTask?.cancel()
    }
}
