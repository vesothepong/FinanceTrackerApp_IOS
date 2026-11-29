
import SwiftUI

struct EditTransactionView: View {

    @Environment(\.dismiss) private var dismiss

    // MARK: - Existing Transaction
    let transaction: LedgerTransaction
    let onUpdated: (LedgerTransaction) -> Void

    // MARK: - Form State
    @State private var title: String
    @State private var amount: String
    @State private var selectedCategoryID: UUID?
    @State private var transactionDate: Date

    @State private var categories: [TransactionCategory] = []
    @State private var isSaving = false
    @State private var errorMessage: String?

    // MARK: - Initializer
    init(
        transaction: LedgerTransaction,
        onUpdated: @escaping (LedgerTransaction) -> Void = { _ in }
    ) {
        self.transaction = transaction
        self.onUpdated = onUpdated

        _title = State(initialValue: transaction.title)
        _amount = State(initialValue: "\(transaction.amount)")
        _selectedCategoryID = State(initialValue: transaction.categoryId)

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"

        _transactionDate = State(
            initialValue: formatter.date(from: transaction.date) ?? Date()
        )
    }

    private var selectedCategory: TransactionCategory? {
        categories.first { $0.id == selectedCategoryID }
    }

    // MARK: - View
    var body: some View {

        Form {

            Section("Transaction Information") {

                TextField("Transaction title", text: $title)

                TextField("Amount", text: $amount)
                    .keyboardType(.decimalPad)
            }

            Section("Category") {

                Picker(
                    "Select Category",
                    selection: $selectedCategoryID
                ) {

                    Text("Choose a category")
                        .tag(nil as UUID?)

                    ForEach(categories) { category in

                        Text(category.name)
                            .tag(category.id as UUID?)
                    }
                }

                if let selectedCategory {

                    LabeledContent("Transaction Type") {

                        Text(selectedCategory.type.capitalized)
                            .fontWeight(.semibold)
                            .foregroundStyle(
                                selectedCategory.type == "income"
                                ? .green : .red
                            )
                    }
                }
            }

            Section("Date") {

                DatePicker(
                    "Transaction Date",
                    selection: $transactionDate,
                    displayedComponents: .date
                )
            }

            Section {

                Button {

                    Task {
                        await updateTransaction()
                    }

                } label: {

                    HStack {

                        Spacer()

                        if isSaving {
                            ProgressView()
                                .padding(.trailing, 8)
                        }

                        Text(
                            isSaving
                            ? "Updating..."
                            : "Update Transaction"
                        )
                        .fontWeight(.semibold)

                        Spacer()
                    }
                }
                .disabled(isSaving)
            }
            
            
        }
        .navigationTitle("Edit Transaction")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await loadCategories()
        }
        .alert("Error", isPresented: Binding(
            get: { errorMessage != nil },
            set: {
                if !$0 {
                    errorMessage = nil
                }
            }
        )) {

            Button("OK", role: .cancel) {
                errorMessage = nil
            }

        } message: {

            Text(errorMessage ?? "Something went wrong.")
        }
    }

    // MARK: - Load Categories
    private func loadCategories() async {

        do {

            categories = try await TransactionService()
                .fetchCategories()

        } catch {

            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Update Transaction
    private func updateTransaction() async {

        // 1. Validate title
        let trimmedTitle = title.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !trimmedTitle.isEmpty else {
            errorMessage = "Please enter a transaction title."
            return
        }

        // 2. Validate amount
        guard let transactionAmount = Decimal(string: amount),
              transactionAmount > 0 else {

            errorMessage = "Please enter a valid amount greater than zero."
            return
        }

        // 3. Validate category
        guard let categoryID = selectedCategoryID else {
            errorMessage = "Please select a category."
            return
        }

        // 4. Format date
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"

        let formattedDate = formatter.string(
            from: transactionDate
        )

        // 5. Send PUT request
        isSaving = true

        defer {
            isSaving = false
        }

        do {

            let result = try await TransactionService()
                .updateTransaction(
                    id: transaction.id,
                    title: trimmedTitle,
                    amount: transactionAmount,
                    categoryId: categoryID,
                    date: formattedDate
                )

            print("Transaction updated: \(result.title)")
            onUpdated(result)
            dismiss()

        } catch {

            errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    NavigationStack {
        EditTransactionView(
            transaction: LedgerTransaction(
                id: UUID(),
                title: "Coffee",
                amount: 5,
                type: .expense,
                category: "Food",
                categoryId: UUID(
                    uuidString: "00000000-0000-0000-0000-000000000011"
                )!,
                date: "2026-11-28"
            )
        )
    }
}
