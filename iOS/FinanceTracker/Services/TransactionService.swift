
import Foundation

struct CreateTransactionRequest: Encodable {

    let title: String
    let amount: Decimal
    let categoryId: UUID
    let date: String
}

struct TransactionService {

    private let baseURL = "http://192.168.22.124:5015"

    func createTransaction(
        title: String,
        amount: Decimal,
        categoryId: UUID,
        date: String
    ) async throws -> LedgerTransaction {

        // 1. Create API URL
        guard let url = URL(
            string: "\(baseURL)/api/transactions"
        ) else {
            throw URLError(.badURL)
        }

        // 2. Configure HTTP request
        var request = URLRequest(url: url)

        request.httpMethod = "POST"

        request.setValue(
            "application/json",
            forHTTPHeaderField: "Content-Type"
        )

        // 3. Prepare JSON body
        let body = CreateTransactionRequest(
            title: title,
            amount: amount,
            categoryId: categoryId,
            date: date
        )

        request.httpBody = try JSONEncoder().encode(body)

        // 4. Send request to backend
        let (data, response) = try await URLSession.shared.data(
            for: request
        )

        // 5. Check HTTP response
        guard let httpResponse = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            let errorMessage = String(
                data: data,
                encoding: .utf8
            ) ?? "Unknown server error"

            throw NSError(
                domain: "TransactionAPI",
                code: httpResponse.statusCode,
                userInfo: [
                    NSLocalizedDescriptionKey: errorMessage
                ]
            )
        }

        // 6. Decode the created transaction
        return try JSONDecoder().decode(
            LedgerTransaction.self,
            from: data
        )
    }
    
    func updateTransaction(
        id: UUID,
        title: String,
        amount: Decimal,
        categoryId: UUID,
        date: String
    ) async throws -> LedgerTransaction {

        // 1. Create API URL using the transaction ID
        guard let url = URL(
            string: "\(baseURL)/api/transactions/\(id)"
        ) else {
            throw URLError(.badURL)
        }

        // 2. Configure HTTP request
        var request = URLRequest(url: url)
        request.httpMethod = "PUT"

        request.setValue(
            "application/json",
            forHTTPHeaderField: "Content-Type"
        )

        // 3. Prepare JSON body
        let body = UpdateTransactionRequest(
            title: title,
            amount: amount,
            categoryId: categoryId,
            date: date
        )

        request.httpBody = try JSONEncoder().encode(body)

        // 4. Send request to backend
        let (data, response) = try await URLSession.shared.data(
            for: request
        )

        // 5. Check HTTP response
        guard let httpResponse = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            let errorMessage = String(
                data: data,
                encoding: .utf8
            ) ?? "Unknown server error"

            throw NSError(
                domain: "TransactionAPI",
                code: httpResponse.statusCode,
                userInfo: [
                    NSLocalizedDescriptionKey: errorMessage
                ]
            )
        }

        // 6. Decode updated transaction
        return try JSONDecoder().decode(
            LedgerTransaction.self,
            from: data
        )
    }
    
    
    func deleteTransaction(id: UUID) async throws {

        // 1. Create API URL using transaction ID
        guard let url = URL(
            string: "\(baseURL)/api/transactions/\(id)"
        ) else {
            throw URLError(.badURL)
        }

        // 2. Configure HTTP request
        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"

        // 3. Send DELETE request
        let (data, response) = try await URLSession.shared.data(
            for: request
        )

        // 4. Check HTTP response
        guard let httpResponse = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }

        // 5. Check whether deletion was successful
        guard (200..<300).contains(httpResponse.statusCode) else {

            let errorMessage = String(
                data: data,
                encoding: .utf8
            ) ?? "Unknown server error"

            throw NSError(
                domain: "TransactionAPI",
                code: httpResponse.statusCode,
                userInfo: [
                    NSLocalizedDescriptionKey: errorMessage
                ]
            )
        }

        print("Transaction deleted successfully!")
    }


    
    func testConnection() async {
        do {
            let result = try await createTransaction(
                title: "Test Coffee",
                amount: 3.50,
                categoryId: UUID(
                    uuidString: "00000000-0000-0000-0000-000000000011"
                )!,
                date: "2026-11-25"
            )

            print("SUCCESS!")
            print("Transaction ID: \(result.id)")
            print("Title: \(result.title)")
            print("Amount: \(result.amount)")

        } catch {
            print("FAILED!")
            print("Error: \(error.localizedDescription)")
        }
    }

    func fetchTransactions() async throws -> TransactionPage {
        guard let url = URL(string: "\(baseURL)/api/transactions") else {
            throw URLError(.badURL)
        }

        let (data, response) = try await URLSession.shared.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            let errorMessage = String(data: data, encoding: .utf8)
                ?? "Unknown server error"

            throw NSError(
                domain: "TransactionAPI",
                code: httpResponse.statusCode,
                userInfo: [
                    NSLocalizedDescriptionKey: errorMessage
                ]
            )
        }

        return try JSONDecoder().decode(TransactionPage.self, from: data)
    }

    func fetchCategories() async throws -> [TransactionCategory] {
        // 1. Create API URL
        guard let url = URL(string: "\(baseURL)/api/categories") else {
            throw URLError(.badURL)
        }

        // 2. Send GET request
        let (data, response) = try await URLSession.shared.data(from: url)

        // 3. Check HTTP response
        guard let httpResponse = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            let errorMessage = String(data: data, encoding: .utf8)
                ?? "Unknown server error"

            throw NSError(
                domain: "CategoryAPI",
                code: httpResponse.statusCode,
                userInfo: [
                    NSLocalizedDescriptionKey: errorMessage
                ]
            )
        }

        // 4. Decode JSON into Swift models
        return try JSONDecoder().decode(
            [TransactionCategory].self,
            from: data
        )
    }


}
