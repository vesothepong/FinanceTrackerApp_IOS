/*
import SwiftUI

struct TransactionDetailView: View {
    @State private var displayedTransaction: LedgerTransaction
    
    @Environment(\.dismiss) private var dismiss

    @State private var isDeleting = false
    @State private var showDeleteConfirmation = false
    @State private var showDeleteError = false
    @State private var deleteErrorMessage = ""
    
    let onTransactionUpdated: () -> Void

    init(
        transaction: LedgerTransaction,
        onTransactionUpdated: @escaping () -> Void = {}
    ) {
        _displayedTransaction = State(initialValue: transaction)
        self.onTransactionUpdated = onTransactionUpdated
    }

    private var isIncome: Bool {
        displayedTransaction.type == .income
    }

    private var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"

        guard let date = formatter.date(from: displayedTransaction.date) else {
            return displayedTransaction.date
        }

        return date.formatted(date: .long, time: .omitted)
    }
    

    
    var body: some View {
        Form {
            Section {
                VStack(spacing: 12) {
                    Image(
                        systemName: isIncome
                            ? "arrow.down.circle.fill"
                            : "arrow.up.circle.fill"
                    )
                    .font(.system(size: 48))
                    .foregroundStyle(isIncome ? .green : .red)

                    Text(displayedTransaction.title)
                        .font(.title2)
                        .fontWeight(.bold)

                    Text(
                        displayedTransaction.amount
                            .formatted(.currency(code: "USD"))
                    )
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundStyle(isIncome ? .green : .red)

                    Text(isIncome ? "Income" : "Expense")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
            }

            Section("Transaction Information") {
                LabeledContent("Title", value: displayedTransaction.title)

                LabeledContent("Amount") {
                    Text(
                        displayedTransaction.amount
                            .formatted(.currency(code: "USD"))
                    )
                }

                LabeledContent(
                    "Type",
                    value: displayedTransaction.type.rawValue.capitalized
                )

                LabeledContent("Category", value: displayedTransaction.category)
                LabeledContent("Date", value: formattedDate)
            }

            Section("Transaction ID") {
                Text(displayedTransaction.id.uuidString)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }

            // Edit Transaction
            Section {
                NavigationLink {
                    EditTransactionView(
                        transaction: displayedTransaction
                    ) { updatedTransaction in
                        displayedTransaction = updatedTransaction
                        onTransactionUpdated()
                    }
                } label: {
                    Label(
                        "Edit Transaction",
                        systemImage: "pencil"
                    )
                    .fontWeight(.semibold)
                }
                .disabled(isDeleting)
            }

            // Delete Transaction
            Section {
                Button(role: .destructive) {
                    showDeleteConfirmation = true
                } label: {
                    HStack {
                        Spacer()

                        if isDeleting {
                            ProgressView()
                                .padding(.trailing, 8)

                            Text("Deleting...")
                        } else {
                            Label(
                                "Delete Transaction",
                                systemImage: "trash"
                            )
                        }

                        Spacer()
                    }
                    .fontWeight(.semibold)
                }
                .disabled(isDeleting)
            }
        }
        .navigationTitle("Transaction Details")
        .navigationBarTitleDisplayMode(.inline)

        // Confirmation Dialog
        .confirmationDialog(
            "Delete Transaction?",
            isPresented: $showDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete Transaction", role: .destructive) {
                Task {
                    await deleteTransaction()
                }
            }

            Button("Cancel", role: .cancel) {}
        } message: {
            Text(
                "Are you sure you want to delete \"\(displayedTransaction.title)\"? This action cannot be undone."
            )
        }

        // Error Alert
        .alert(
            "Unable to Delete Transaction",
            isPresented: $showDeleteError
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(deleteErrorMessage)
        }
    }

    
    private func deleteTransaction() async {

        guard !isDeleting else {
            return
        }

        isDeleting = true

        defer {
            isDeleting = false
        }

        do {

            let service = TransactionService()

            try await service.deleteTransaction(
                id: displayedTransaction.id
            )

            // Notify ContentView to reload transactions.
            onTransactionUpdated()

            // Return to the transaction list.
            dismiss()

        } catch {

            deleteErrorMessage = error.localizedDescription
            showDeleteError = true
        }
    }

}

#Preview {
    NavigationStack {
        TransactionDetailView(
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
*/


import SwiftUI

struct TransactionDetailView: View {
    @State private var displayedTransaction: LedgerTransaction
    
    @Environment(\.dismiss) private var dismiss

    @State private var isDeleting = false
    @State private var showDeleteConfirmation = false
    @State private var showDeleteError = false
    @State private var deleteErrorMessage = ""
    
    let onTransactionUpdated: () -> Void

    init(
        transaction: LedgerTransaction,
        onTransactionUpdated: @escaping () -> Void = {}
    ) {
        _displayedTransaction = State(initialValue: transaction)
        self.onTransactionUpdated = onTransactionUpdated
    }

    private var isIncome: Bool {
        displayedTransaction.type == .income
    }

    private var formattedDate: String {
        guard let date = LedgerFormatters.date(from: displayedTransaction.date) else {
            return displayedTransaction.date
        }

        return date.formatted(date: .long, time: .omitted)
    }
    

    
    var body: some View {
        Form {
            Section {
                VStack(spacing: 12) {
                    Image(
                        systemName: isIncome
                            ? "arrow.down.circle.fill"
                            : "arrow.up.circle.fill"
                    )
                    .font(.system(size: 48))
                    .foregroundStyle(isIncome ? .green : .red)

                    Text(displayedTransaction.title)
                        .font(.title2)
                        .fontWeight(.bold)

                    Text(
                        displayedTransaction.amount
                            .formatted(.currency(code: "USD"))
                    )
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundStyle(isIncome ? .green : .red)

                    Text(isIncome ? "Income" : "Expense")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
            }

            Section("Transaction Information") {
                LabeledContent("Title", value: displayedTransaction.title)

                LabeledContent("Amount") {
                    Text(
                        displayedTransaction.amount
                            .formatted(.currency(code: "USD"))
                    )
                }

                LabeledContent(
                    "Type",
                    value: displayedTransaction.type.rawValue.capitalized
                )

                LabeledContent("Category", value: displayedTransaction.category)
                LabeledContent("Date", value: formattedDate)
            }

            Section("Transaction ID") {
                Text(displayedTransaction.id.uuidString)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }

            // Edit Transaction
            Section {
                NavigationLink {
                    EditTransactionView(
                        transaction: displayedTransaction
                    ) { updatedTransaction in
                        displayedTransaction = updatedTransaction
                        onTransactionUpdated()
                    }
                } label: {
                    Label(
                        "Edit Transaction",
                        systemImage: "pencil"
                    )
                    .fontWeight(.semibold)
                }
                .disabled(isDeleting)
            }

            // Delete Transaction
            Section {
                Button(role: .destructive) {
                    showDeleteConfirmation = true
                } label: {
                    HStack {
                        Spacer()

                        if isDeleting {
                            ProgressView()
                                .padding(.trailing, 8)

                            Text("Deleting...")
                        } else {
                            Label(
                                "Delete Transaction",
                                systemImage: "trash"
                            )
                        }

                        Spacer()
                    }
                    .fontWeight(.semibold)
                }
                .disabled(isDeleting)
            }
        }
        .navigationTitle("Transaction Details")
        .navigationBarTitleDisplayMode(.inline)

        // Confirmation Dialog
        .confirmationDialog(
            "Delete Transaction?",
            isPresented: $showDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete Transaction", role: .destructive) {
                Task {
                    await deleteTransaction()
                }
            }

            Button("Cancel", role: .cancel) {}
        } message: {
            Text(
                "Are you sure you want to delete \"\(displayedTransaction.title)\"? This action cannot be undone."
            )
        }

        // Error Alert
        .alert(
            "Unable to Delete Transaction",
            isPresented: $showDeleteError
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(deleteErrorMessage)
        }
    }

    
    private func deleteTransaction() async {

        guard !isDeleting else {
            return
        }

        isDeleting = true

        defer {
            isDeleting = false
        }

        do {

            let service = TransactionService()

            try await service.deleteTransaction(
                id: displayedTransaction.id
            )

            // Notify ContentView to reload transactions.
            onTransactionUpdated()

            // Return to the transaction list.
            dismiss()

        } catch {

            deleteErrorMessage = error.localizedDescription
            showDeleteError = true
        }
    }

}

#Preview {
    NavigationStack {
        TransactionDetailView(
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
