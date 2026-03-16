import Foundation

struct Transaction {
    let id: UUID
    let type: TransactionType
    let amount: Double
    let category: String
    let date: Date
    let memo: String
    
    enum TransactionType {
        case income  // 収入
        case expense // 支出
    }
    
    init(type: TransactionType, amount: Double, category: String, date: Date, memo: String = "") {
        self.id = UUID()
        self.type = type
        self.amount = amount
        self.category = category
        self.date = date
        self.memo = memo
    }
}
