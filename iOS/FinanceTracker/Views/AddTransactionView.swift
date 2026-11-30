

import SwiftUI

struct AddTransactionView: View {

    @Environment(\.dismiss) private var dismiss

    // MARK: - Form State

    @State private var title = ""
    @State private var amount = ""
    @State private var selectedCategoryID: UUID?
    @State private var transactionDate = Date()

    // MARK: - Category State

    @State private var categories: [TransactionCategory] = []
    @State private var isLoadingCategories = true
    @State private var categoryError: String?

    // MARK: - Saving State

    @State private var isSaving = false
    @State private var errorMessage: String?

    private var selectedCategory: TransactionCategory? {
        categories.first { $0.id == selectedCategoryID }
    }

    var body: some View {

        NavigationStack {

            Form {

                Section("Transaction Information") {

                    TextField("Transaction title", text: $title)
                        .textInputAutocapitalization(.sentences)

                    TextField("Amount (USD)", text: $amount)
                        .keyboardType(.decimalPad)
                }

                Section("Category") {

                    if isLoadingCategories {

                        HStack {
                            ProgressView()
                            Text("Loading categories...")
                                .foregroundStyle(.secondary)
                        }

                    } else if let categoryError {

                        Text(categoryError)
                            .foregroundStyle(.red)

                        Button("Retry Loading Categories") {
                            Task { await loadCategories() }
                        }

                    } else if categories.isEmpty {

                        ContentUnavailableView(
                            "No Categories",
                            systemImage: "folder",
                            description: Text("No transaction categories are available.")
                        )

                    } else {

                        Picker("Select Category", selection: $selectedCategoryID) {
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
                                        selectedCategory.type == "income" ? .green : .red
                                    )
                            }
                        }
                    }
                }

                Section("Date") {

                    // The API rejects future dates, so don't offer them.
                    DatePicker(
                        "Transaction Date",
                        selection: $transactionDate,
                        in: ...Date(),
                        displayedComponents: .date
                    )
                }

                Section {

                    Button {
                        Task { await saveTransaction() }
                    } label: {
                        HStack {
                            Spacer()

                            if isSaving {
                                ProgressView()
                                    .padding(.trailing, 8)
                            }

                            Text(isSaving ? "Saving..." : "Save Transaction")
                                .fontWeight(.semibold)

                            Spacer()
                        }
                    }
                    .disabled(
                        isSaving ||
                        isLoadingCategories ||
                        categoryError != nil ||
                        categories.isEmpty
                    )
                }
            }
            .navigationTitle("Add Transaction")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .disabled(isSaving)
                }
            }
            .task {
                await loadCategories()
            }
            .alert(
                "Unable to Save Transaction",
                isPresented: Binding(
                    get: { errorMessage != nil },
                    set: { if !$0 { errorMessage = nil } }
                )
            ) {
                Button("OK", role: .cancel) { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "Something went wrong.")
            }
        }
        .interactiveDismissDisabled(isSaving)
    }

    // MARK: - Load Categories

    private func loadCategories() async {

        isLoadingCategories = true
        categoryError = nil

        defer { isLoadingCategories = false }

        do {
            let result = try await TransactionService().fetchCategories()

            guard !Task.isCancelled else { return }

            categories = result

            if let selectedCategoryID,
               !result.contains(where: { $0.id == selectedCategoryID }) {
                self.selectedCategoryID = nil
            }

        } catch {
            guard !Task.isCancelled else { return }
            categoryError = error.localizedDescription
        }
    }

    // MARK: - Save Transaction

    private func saveTransaction() async {

        guard !isSaving else { return }

        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedTitle.isEmpty else {
            errorMessage = "Please enter a transaction title."
            return
        }

        guard let transactionAmount = AmountInput.parse(amount),
              transactionAmount > 0 else {
            errorMessage = "Please enter a valid amount greater than zero."
            return
        }

        guard AmountInput.hasAtMostTwoDecimals(transactionAmount) else {
            errorMessage = "Amounts can have at most two decimal places."
            return
        }

        guard let category = selectedCategory else {
            errorMessage = "Please select a valid category."
            return
        }

        isSaving = true
        defer { isSaving = false }

        do {
            _ = try await TransactionService().createTransaction(
                title: trimmedTitle,
                amount: transactionAmount,
                categoryId: category.id,
                date: LedgerFormatters.apiString(from: transactionDate)
            )

            // ContentView reloads the list when this sheet is dismissed.
            dismiss()

        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    AddTransactionView()
}
