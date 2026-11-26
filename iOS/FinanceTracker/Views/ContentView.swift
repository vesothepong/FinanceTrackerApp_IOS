import Foundation
import SwiftUI




struct ContentView: View {
    private enum LoadState {
        case loading
        case loaded([LedgerTransaction])
        case failed(String)
    }

    @State private var state: LoadState = .loading
    @State private var retryCount = 0

    var body: some View {

        NavigationStack {

            Group {
                switch state {
                case .loading:
                    ProgressView("Loading transactions…")

                case .loaded(let transactions):
                    if transactions.isEmpty {
                        ContentUnavailableView(
                            "No transactions",
                            systemImage: "list.bullet"
                        )
                    } else {
                        List(transactions) { transaction in
                            LabeledContent {
                                Text(transaction.signedAmount.formatted(.currency(code: "USD")))
                                    .monospacedDigit()
                            } label: {
                                VStack(alignment: .leading) {
                                    Text(transaction.title)
                                    Text("\(transaction.category) · \(transaction.date)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }

                case .failed(let message):
                    ContentUnavailableView {
                        Label("Couldn’t load transactions", systemImage: "wifi.exclamationmark")
                    } description: {
                        Text(message)
                    } actions: {
                        Button("Retry") { retryCount += 1 }
                    }
                }
            }
            .navigationTitle("Transactions")
            .toolbar {
                        ToolbarItem(placement: .bottomBar) {
                            Button("Test POST API") {
                                Task {
                                    await TransactionService().testConnection()
                                }
                            }
                        }
                    }
            .task(id: retryCount) { await loadTransactions() }
        }

    }


    private func loadTransactions() async {
        state = .loading

        do {
            let page = try await TransactionService().fetchTransactions()

            state = .loaded(page.items)

        } catch {
            if !Task.isCancelled {
                state = .failed(error.localizedDescription)
            }
        }
    }

}
#Preview{
    ContentView()
}
