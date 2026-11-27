
import Foundation

struct TransactionCategory: Decodable, Identifiable {
    let id: UUID
    let name: String
    let type: String
}
