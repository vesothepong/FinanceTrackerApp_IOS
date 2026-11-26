
import Foundation

struct TransactionPage: Decodable {
    let items: [LedgerTransaction]
    let hasMore: Bool
}
