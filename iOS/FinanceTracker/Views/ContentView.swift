/*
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
    @State private var refreshError: String?
    
    @State private var showAddTransaction = false
    @State private var selectedFilter: TransactionFilter = .all
    
    @State private var selectedMonth = Date()
    @State private var latestLoadID = UUID()
    
    var body: some View {
        NavigationStack {

            Group {
                switch state {
                case .loading:
                    ProgressView("Loading transactions…")

                
                case .loaded(let transactions):

                    List {

                        // MARK: - Month Selector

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

                        // MARK: - Monthly Overview

                        Section {
                            VStack(alignment: .leading, spacing: 16) {

                                Text("Monthly Overview")
                                    .font(.headline)

                                // Balance Card

                                VStack(alignment: .leading, spacing: 8) {

                                    Text("MONTHLY BALANCE")
                                        .font(.caption)
                                        .fontWeight(.semibold)
                                        .foregroundStyle(.white.opacity(0.8))

                                    Text(
                                        balance(from: monthlyTransactions)
                                            .formatted(.currency(code: "USD"))
                                    )
                                    .font(.system(size: 30, weight: .bold))
                                    .foregroundStyle(.white)
                                    .monospacedDigit()

                                    Text(selectedMonth.formatted(
                                        .dateTime.month(.wide).year()
                                    ))
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.8))
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(18)
                                .background(
                                    LinearGradient(
                                        colors: [.blue, .indigo],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 20))

                                // Income and Expense Cards

                                HStack(spacing: 12) {

                                    dashboardCard(
                                        title: "Income",
                                        amount: totalIncome(from: monthlyTransactions),
                                        symbol: "arrow.down.left",
                                        tint: .green
                                    )

                                    dashboardCard(
                                        title: "Expenses",
                                        amount: totalExpense(from: monthlyTransactions),
                                        symbol: "arrow.up.right",
                                        tint: .red
                                    )
                                }
                            }
                            .padding(.vertical, 8)
                        }
                        .listRowInsets(
                            EdgeInsets(
                                top: 8,
                                leading: 16,
                                bottom: 8,
                                trailing: 16
                            )
                        )
                        .listRowBackground(Color.clear)

                        // MARK: - Transaction Filter

                        Picker("Filter", selection: $selectedFilter) {
                            ForEach(TransactionFilter.allCases, id: \.self) { filter in
                                Text(filter.rawValue)
                                    .tag(filter)
                            }
                        }
                        .pickerStyle(.segmented)

                        // MARK: - Recent Transactions

                        let filtered = filteredTransactions(
                            from: monthlyTransactions
                        )

                        Section("Recent Transactions") {

                            if filtered.isEmpty {

                                ContentUnavailableView(
                                    "No Transactions",
                                    systemImage: "tray",
                                    description: Text(
                                        transactions.isEmpty
                                        ? "Start by adding your first transaction."
                                        : "There are no \(selectedFilter.rawValue.lowercased()) transactions for this month."
                                    )
                                )

                            } else {

                                ForEach(filtered) { transaction in

                                    NavigationLink {

                                        TransactionDetailView(
                                            transaction: transaction,
                                            onTransactionUpdated: {
                                                Task {
                                                    await loadTransactions(
                                                        preservingCurrentData: true
                                                    )
                                                }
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

                                                Text(
                                                    "\(transaction.category) · \(transaction.date)"
                                                )
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .refreshable {
                        await loadTransactions(preservingCurrentData: true)
                    }


                case .failed(let message):
                    ContentUnavailableView {
                        Label("Couldn’t load transactions", systemImage: "wifi.exclamationmark")
                    } description: {
                        Text(message)
                    } actions: {
                        Button("Retry") {
                            Task {
                                await loadTransactions()
                            }
                        }
                    }
                }
            }
            .navigationTitle("Dashboard")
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
                Task {
                    await loadTransactions(
                        preservingCurrentData: true
                    )
                }
            }) {
                AddTransactionView()
            }
            .task {
                await loadTransactions()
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

        // Identify this particular API request.
        let requestID = UUID()
        latestLoadID = requestID

        let previousState = state

        if !preservingCurrentData {
            state = .loading
        } else if case .loaded = state {
            // Keep the existing transactions visible.
        } else {
            state = .loading
        }

        do {
            let page = try await TransactionService().fetchTransactions()

            // Ignore cancelled or outdated requests.
            guard !Task.isCancelled,
                  latestLoadID == requestID else {
                return
            }

            state = .loaded(page.items)
            refreshError = nil

        } catch {

            guard !Task.isCancelled,
                  latestLoadID == requestID else {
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
    
    
    private func dashboardCard(
        title: String,
        amount: Decimal,
        symbol: String,
        tint: Color
    ) -> some View {

        VStack(alignment: .leading, spacing: 12) {

            HStack(spacing: 6) {

                Image(systemName: symbol)
                    .foregroundStyle(tint)

                Text(title)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Text(amount.formatted(.currency(code: "USD")))
                .font(.headline)
                .fontWeight(.bold)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(tint.opacity(0.10))
        .clipShape(RoundedRectangle(cornerRadius: 16))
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
*/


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
    @State private var refreshError: String?
    
    @State private var showAddTransaction = false
    @State private var selectedFilter: TransactionFilter = .all
    
    @State private var selectedMonth = Date()
    @State private var latestLoadID = UUID()

    @State private var transactionPendingDelete: LedgerTransaction?
    
    var body: some View {
        NavigationStack {

            Group {
                switch state {
                case .loading:
                    ProgressView("Loading transactions…")

                
                case .loaded(let transactions):

                    List {

                        // MARK: - Month Selector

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

                        // MARK: - Monthly Overview

                        Section {
                            VStack(alignment: .leading, spacing: 16) {

                                Text("Monthly Overview")
                                    .font(.headline)

                                // Balance Card

                                VStack(alignment: .leading, spacing: 8) {

                                    Text("MONTHLY BALANCE")
                                        .font(.caption)
                                        .fontWeight(.semibold)
                                        .foregroundStyle(.white.opacity(0.8))

                                    Text(
                                        balance(from: monthlyTransactions)
                                            .formatted(.currency(code: "USD"))
                                    )
                                    .font(.system(size: 30, weight: .bold))
                                    .foregroundStyle(.white)
                                    .monospacedDigit()

                                    Text(selectedMonth.formatted(
                                        .dateTime.month(.wide).year()
                                    ))
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.8))
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(18)
                                .background(
                                    LinearGradient(
                                        colors: [.blue, .indigo],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 20))

                                // Income and Expense Cards

                                HStack(spacing: 12) {

                                    dashboardCard(
                                        title: "Income",
                                        amount: totalIncome(from: monthlyTransactions),
                                        symbol: "arrow.down.left",
                                        tint: .green
                                    )

                                    dashboardCard(
                                        title: "Expenses",
                                        amount: totalExpense(from: monthlyTransactions),
                                        symbol: "arrow.up.right",
                                        tint: .red
                                    )
                                }
                            }
                            .padding(.vertical, 8)
                        }
                        .listRowInsets(
                            EdgeInsets(
                                top: 8,
                                leading: 16,
                                bottom: 8,
                                trailing: 16
                            )
                        )
                        .listRowBackground(Color.clear)

                        // MARK: - Transaction Filter

                        Picker("Filter", selection: $selectedFilter) {
                            ForEach(TransactionFilter.allCases, id: \.self) { filter in
                                Text(filter.rawValue)
                                    .tag(filter)
                            }
                        }
                        .pickerStyle(.segmented)

                        // MARK: - Recent Transactions

                        let filtered = filteredTransactions(
                            from: monthlyTransactions
                        )

                        Section("Recent Transactions") {

                            if filtered.isEmpty {

                                ContentUnavailableView(
                                    "No Transactions",
                                    systemImage: "tray",
                                    description: Text(
                                        emptyStateMessage(
                                            hasAnyTransactions: !transactions.isEmpty
                                        )
                                    )
                                )

                            } else {

                                ForEach(filtered) { transaction in

                                    NavigationLink {

                                        TransactionDetailView(
                                            transaction: transaction,
                                            onTransactionUpdated: {
                                                Task {
                                                    await loadTransactions(
                                                        preservingCurrentData: true
                                                    )
                                                }
                                            }
                                        )

                                    } label: {

                                        LabeledContent {

                                            Text(
                                                transaction.signedAmount
                                                    .formatted(.currency(code: "USD"))
                                            )
                                            .monospacedDigit()
                                            .foregroundStyle(
                                                transaction.type == .income ? .green : .red
                                            )

                                        } label: {

                                            VStack(alignment: .leading) {

                                                Text(transaction.title)

                                                Text(
                                                    "\(transaction.category) · \(LedgerFormatters.displayDate(from: transaction.date))"
                                                )
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                            }
                                        }
                                    }
                                    .swipeActions(
                                        edge: .trailing,
                                        allowsFullSwipe: false
                                    ) {
                                        Button(role: .destructive) {
                                            transactionPendingDelete = transaction
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .refreshable {
                        await loadTransactions(preservingCurrentData: true)
                    }


                case .failed(let message):
                    ContentUnavailableView {
                        Label("Couldn’t load transactions", systemImage: "wifi.exclamationmark")
                    } description: {
                        Text(message)
                    } actions: {
                        Button("Retry") {
                            Task {
                                await loadTransactions()
                            }
                        }
                    }
                }
            }
            .navigationTitle("Dashboard")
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
                Task {
                    await loadTransactions(
                        preservingCurrentData: true
                    )
                }
            }) {
                AddTransactionView()
            }
            .task {
                await loadTransactions()
            }
            .confirmationDialog(
                "Delete Transaction?",
                isPresented: Binding(
                    get: { transactionPendingDelete != nil },
                    set: { if !$0 { transactionPendingDelete = nil } }
                ),
                titleVisibility: .visible,
                presenting: transactionPendingDelete
            ) { transaction in
                Button("Delete Transaction", role: .destructive) {
                    Task { await delete(transaction) }
                }
                Button("Cancel", role: .cancel) {}
            } message: { transaction in
                Text("Are you sure you want to delete \"\(transaction.title)\"? This action cannot be undone.")
            }
            .alert(
                "Something Went Wrong",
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

        // Identify this particular API request.
        let requestID = UUID()
        latestLoadID = requestID

        let previousState = state

        if !preservingCurrentData {
            state = .loading
        } else if case .loaded = state {
            // Keep the existing transactions visible.
        } else {
            state = .loading
        }

        do {
            let page = try await TransactionService().fetchTransactions()

            // Ignore cancelled or outdated requests.
            guard !Task.isCancelled,
                  latestLoadID == requestID else {
                return
            }

            state = .loaded(page.items)
            refreshError = nil

        } catch {

            guard !Task.isCancelled,
                  latestLoadID == requestID else {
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


    
    private func emptyStateMessage(hasAnyTransactions: Bool) -> String {
        if !hasAnyTransactions {
            return "Start by adding your first transaction."
        }
        if monthlyTransactions.isEmpty {
            return "There are no transactions for this month."
        }
        let filterName = selectedFilter.rawValue.lowercased()
        return "There are no \(filterName) transactions for this month."
    }

    private func delete(_ transaction: LedgerTransaction) async {
        do {
            try await TransactionService().deleteTransaction(id: transaction.id)
            await loadTransactions(preservingCurrentData: true)
        } catch {
            refreshError = error.localizedDescription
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
    
    
    private func dashboardCard(
        title: String,
        amount: Decimal,
        symbol: String,
        tint: Color
    ) -> some View {

        VStack(alignment: .leading, spacing: 12) {

            HStack(spacing: 6) {

                Image(systemName: symbol)
                    .foregroundStyle(tint)

                Text(title)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Text(amount.formatted(.currency(code: "USD")))
                .font(.headline)
                .fontWeight(.bold)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(tint.opacity(0.10))
        .clipShape(RoundedRectangle(cornerRadius: 16))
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
    
    private var monthlyTransactions: [LedgerTransaction] {
        let calendar = Calendar.current

        return allTransactions.filter { transaction in
            guard let transactionDate = LedgerFormatters.date(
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
