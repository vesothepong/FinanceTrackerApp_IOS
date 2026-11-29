
import Foundation

struct CreateTransactionRequest: Encodable {
    let title: String
    let amount: Decimal
    let categoryId: UUID
    let date: String
}

struct TransactionService {

    // MARK: - Configuration

    private let baseURL = "http://172.20.10.13:5015"
    private let timeoutInterval: TimeInterval = 15

    // MARK: - API Errors

    private enum APIError: LocalizedError {
        case invalidResponse
        case serverError(statusCode: Int, message: String)

        var errorDescription: String? {
            switch self {
            case .invalidResponse:
                return "The server returned an invalid response."

            case .serverError(let statusCode, let message):
                return "Server error (\(statusCode)): \(message)"
            }
        }
    }

    // MARK: - Request Builder

    private func makeRequest(
        path: String,
        method: String,
        body: Data? = nil
    ) throws -> URLRequest {

        guard let url = URL(string: "\(baseURL)\(path)") else {
            throw URLError(.badURL)
        }

        var request = URLRequest(url: url)

        request.httpMethod = method
        request.timeoutInterval = timeoutInterval

        request.setValue(
            "application/json",
            forHTTPHeaderField: "Accept"
        )

        if body != nil {
            request.setValue(
                "application/json",
                forHTTPHeaderField: "Content-Type"
            )
        }

        request.httpBody = body

        return request
    }

    // MARK: - Shared Response Handler

    private func send<T: Decodable>(
        _ request: URLRequest,
        decoding type: T.Type
    ) async throws -> T {

        let (data, response) = try await URLSession.shared.data(
            for: request
        )

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            let message = String(
                data: data,
                encoding: .utf8
            ) ?? "Unknown server error"

            throw APIError.serverError(
                statusCode: httpResponse.statusCode,
                message: message
            )
        }

        return try JSONDecoder().decode(type, from: data)
    }

    private func sendWithoutDecoding(
        _ request: URLRequest
    ) async throws {

        let (data, response) = try await URLSession.shared.data(
            for: request
        )

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            let message = String(
                data: data,
                encoding: .utf8
            ) ?? "Unknown server error"

            throw APIError.serverError(
                statusCode: httpResponse.statusCode,
                message: message
            )
        }
    }

    // MARK: - GET Transactions

    func fetchTransactions() async throws -> TransactionPage {

        let request = try makeRequest(
            path: "/api/transactions",
            method: "GET"
        )

        return try await send(
            request,
            decoding: TransactionPage.self
        )
    }

    // MARK: - GET Categories

    func fetchCategories() async throws -> [TransactionCategory] {

        let request = try makeRequest(
            path: "/api/categories",
            method: "GET"
        )

        return try await send(
            request,
            decoding: [TransactionCategory].self
        )
    }

    // MARK: - POST Create Transaction

    func createTransaction(
        title: String,
        amount: Decimal,
        categoryId: UUID,
        date: String
    ) async throws -> LedgerTransaction {

        let body = CreateTransactionRequest(
            title: title,
            amount: amount,
            categoryId: categoryId,
            date: date
        )

        let bodyData = try JSONEncoder().encode(body)

        let request = try makeRequest(
            path: "/api/transactions",
            method: "POST",
            body: bodyData
        )

        return try await send(
            request,
            decoding: LedgerTransaction.self
        )
    }

    // MARK: - PUT Update Transaction

    func updateTransaction(
        id: UUID,
        title: String,
        amount: Decimal,
        categoryId: UUID,
        date: String
    ) async throws -> LedgerTransaction {

        let body = UpdateTransactionRequest(
            title: title,
            amount: amount,
            categoryId: categoryId,
            date: date
        )

        let bodyData = try JSONEncoder().encode(body)

        let request = try makeRequest(
            path: "/api/transactions/\(id)",
            method: "PUT",
            body: bodyData
        )

        return try await send(
            request,
            decoding: LedgerTransaction.self
        )
    }

    // MARK: - DELETE Transaction

    func deleteTransaction(id: UUID) async throws {

        let request = try makeRequest(
            path: "/api/transactions/\(id)",
            method: "DELETE"
        )

        try await sendWithoutDecoding(request)
    }
}
