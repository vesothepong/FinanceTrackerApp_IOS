
import SwiftUI

struct AddTransactionView: View {
    @Environment(\.dismiss) private var dismiss
    // MARK: - Form State

    @State private var title = ""
    @State private var amount = ""

    @State private var selectedCategoryID: UUID?
    @State private var transactionDate = Date()

    @State private var categories: [TransactionCategory] = []
    
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var isLoadingCategories = false

    private var selectedCategory: TransactionCategory? {
        categories.first { $0.id == selectedCategoryID }
    }
    var body: some View {
        NavigationStack {
            Form {

                Section("Transaction Information") {

                    TextField("Transaction title", text: $title)

                    TextField("Amount", text: $amount)
                        .keyboardType(.decimalPad)

                }
                Section("Category") {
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
                            await saveTransaction()
                        }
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
                    .disabled(isSaving)
                }

            }
            .navigationTitle("Add Transaction")
            .navigationBarTitleDisplayMode(.inline)
            .task {
                do {
                    categories = try await TransactionService().fetchCategories()
                } catch {
                    print("Failed to load categories: \(error.localizedDescription)")
                }
            }
            
            .alert("Error", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {
                    errorMessage = nil
                }
            } message: {
                Text(errorMessage ?? "Something went wrong.")
            }
        }
        
    }
    private func saveTransaction() async {

        // 1. Validate title
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)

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
        let formattedDate = formatter.string(from: transactionDate)

        // 5. Send transaction to backend
        isSaving = true
        defer {
            isSaving = false
        }

        do {
            let result = try await TransactionService().createTransaction(
                title: trimmedTitle,
                amount: transactionAmount,
                categoryId: categoryID,
                date: formattedDate
            )

            print("Transaction created successfully: \(result.title)")

            dismiss()

        } catch {
            errorMessage = error.localizedDescription
        }
    }
}



#Preview {
    AddTransactionView()
}
