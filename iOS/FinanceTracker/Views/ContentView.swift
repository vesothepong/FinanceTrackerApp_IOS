import Foundation
import SwiftUI




struct ContentView: View {
    private enum TransactionFilter: String, CaseIterable {
        case all = "All"
        case income = "Income"
        case expense = "Expense"
    }
    
    private enum LoadState {
        case loading
        case loaded([LedgerTransaction])
        case failed(String)
    }

    private var allTransactions: [LedgerTransaction] {
        if case .loaded(let transactions) = state {
            return transactions
        }
        return []
    }
    private var isCurrentMonth: Bool {
        Calendar.current.isDate(
            selectedMonth,
            equalTo: Date(),
            toGranularity: .month
        )
    }

    @State private var state: LoadState = .loading
    @State private var retryCount = 0
    @State private var refreshError: String?
    
    @State private var showAddTransaction = false
    @State private var selectedFilter: TransactionFilter = .all
    
    @State private var selectedMonth = Date()
    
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
                            systemImage: "list.bullet",
                            description: Text("Your transactions will appear here.")
                        )
                    } else {
                        List {
                            Section {
                                HStack {
                                    Button {
                                        previousMonth()
                                    } label: {
                                        Image(systemName: "chevron.left")
                                    }

                                    Spacer()

                                    Text(selectedMonth.formatted(
                                        .dateTime.month(.wide).year()
                                    ))
                                    .font(.headline)

                                    Spacer()

                                    Button {
                                        nextMonth()
                                    } label: {
                                        Image(systemName: "chevron.right")
                                    }
                                    .disabled(isCurrentMonth)
                                    
                                }
                                .buttonStyle(.plain)
                            }
                            
                            Section("Transaction Summary") {
                                VStack(alignment: .leading, spacing: 16) {

                                    HStack {
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text("Total Income")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)

                                            Text(
                                                totalIncome(from: monthlyTransactions)
                                                    .formatted(.currency(code: "USD"))
                                            )
                                            .font(.title3)
                                            .fontWeight(.semibold)
                                            .foregroundStyle(.green)
                                        }

                                        Spacer()

                                        VStack(alignment: .trailing, spacing: 4) {
                                            Text("Total Expense")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)

                                            Text(
                                                totalExpense(from: monthlyTransactions)
                                                    .formatted(.currency(code: "USD"))
                                            )
                                            .font(.title3)
                                            .fontWeight(.semibold)
                                            .foregroundStyle(.red)
                                        }
                                    }

                                    Divider()

                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Balance")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)

                                        Text(
                                            balance(from: monthlyTransactions)
                                                .formatted(.currency(code: "USD"))
                                        )
                                        .font(.title)
                                        .fontWeight(.bold)
                                    }
                                }
                                .padding(.vertical, 8)
                            }
                            
                            Picker("Filter", selection: $selectedFilter) {
                                ForEach(TransactionFilter.allCases, id: \.self) { filter in
                                    Text(filter.rawValue)
                                        .tag(filter)
                                }
                            }
                            .pickerStyle(.segmented)

                            let filtered = filteredTransactions(from: monthlyTransactions)

                            if filtered.isEmpty {
                                ContentUnavailableView(
                                    "No Transactions",
                                    systemImage: "tray",
                                    description: Text("There are no \(selectedFilter.rawValue.lowercased()) transactions.")
                                )
                            } else {
                                ForEach(filtered) { transaction in
                                    NavigationLink {
                                        TransactionDetailView(
                                            transaction: transaction,
                                            onTransactionUpdated: {
                                                retryCount += 1
                                            }
                                        )
                                    } label: {
                                        LabeledContent {
                                            Text(
                                                transaction.signedAmount
                                                    .formatted(.currency(code: "USD"))
                                            )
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
                            }
                        }
                        .refreshable {
                            await loadTransactions(preservingCurrentData: true)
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
                    // Add Transaction button
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            showAddTransaction = true
                        } label: {
                            Image(systemName: "plus")
                        }
                    }
                
                }
            .sheet(isPresented: $showAddTransaction, onDismiss: {
                // Refresh transactions when the form closes
                retryCount += 1
            }) {
                AddTransactionView()
            }
            .task(id: retryCount) {
                await loadTransactions(preservingCurrentData: true)
            }
            .alert(
                "Unable to Refresh",
                isPresented: Binding(
                    get: { refreshError != nil },
                    set: { if !$0 { refreshError = nil } }
                )
            ) {
                Button("OK", role: .cancel) {
                    refreshError = nil
                }
            } message: {
                Text(refreshError ?? "Please try again.")
            }
        }

    }

    private func loadTransactions(
        preservingCurrentData: Bool = false
    ) async {

        let previousState = state

        if !preservingCurrentData {
            state = .loading
        } else if case .loaded = state {
            // Keep existing transactions visible.
        } else {
            state = .loading
        }

        do {
            let page = try await TransactionService().fetchTransactions()

            state = .loaded(page.items)
            refreshError = nil

        } catch {

            guard !Task.isCancelled else {
                return
            }

            if preservingCurrentData,
               case .loaded = previousState {

                refreshError = error.localizedDescription

            } else {

                state = .failed(error.localizedDescription)
            }
        }
    }
    
    private func filteredTransactions(
        from transactions: [LedgerTransaction]
    ) -> [LedgerTransaction] {

        switch selectedFilter {
        case .all:
            return transactions

        case .income:
            return transactions.filter { $0.type == .income }

        case .expense:
            return transactions.filter { $0.type == .expense }
        }
    }
    
    private func totalAmount(
        for type: LedgerTransaction.TransactionType,
        in transactions: [LedgerTransaction]
    ) -> Decimal {

        transactions
            .filter { $0.type == type }
            .reduce(Decimal.zero) { total, transaction in
                total + transaction.amount
            }
    }
    
    private func totalIncome(
        from transactions: [LedgerTransaction]
    ) -> Decimal {
        totalAmount(for: .income, in: transactions)
    }

    private func totalExpense(
        from transactions: [LedgerTransaction]
    ) -> Decimal {
        totalAmount(for: .expense, in: transactions)
    }

    private func balance(
        from transactions: [LedgerTransaction]
    ) -> Decimal {
        totalIncome(from: transactions) - totalExpense(from: transactions)
    }
    
    private let transactionDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
    
    private var monthlyTransactions: [LedgerTransaction] {
        let calendar = Calendar.current

        return allTransactions.filter { transaction in
            guard let transactionDate = transactionDateFormatter.date(
                from: transaction.date
            ) else {
                return false
            }

            return calendar.isDate(
                transactionDate,
                equalTo: selectedMonth,
                toGranularity: .month
            )
        }
    }
    
    private func previousMonth() {
        if let newDate = Calendar.current.date(
            byAdding: .month,
            value: -1,
            to: selectedMonth
        ) {
            selectedMonth = newDate
        }
    }

    private func nextMonth() {
        if let newDate = Calendar.current.date(
            byAdding: .month,
            value: 1,
            to: selectedMonth
        ) {
            selectedMonth = newDate
        }
    }

}
#Preview{
    ContentView()
}
