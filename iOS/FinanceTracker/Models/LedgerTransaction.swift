
import Foundation

struct LedgerTransaction: Decodable, Identifiable {
    let id: UUID
    let title: String
    let amount: Decimal
    let type: TransactionType
    let category: String
    let categoryId: UUID
    let date: String

    enum TransactionType: String, Decodable {
        case income
        case expense
    }

    var signedAmount: Decimal {
        type == .expense ? -amount : amount
    }
}
