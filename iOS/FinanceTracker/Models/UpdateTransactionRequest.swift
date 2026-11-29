
import Foundation

struct UpdateTransactionRequest: Encodable {
    let title: String
    let amount: Decimal
    let categoryId: UUID
    let date: String
}
