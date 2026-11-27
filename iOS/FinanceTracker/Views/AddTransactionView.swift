
import SwiftUI

struct AddTransactionView: View {

    // MARK: - Form State

    @State private var title = ""
    @State private var amount = ""

    @State private var selectedCategoryID: UUID?
    @State private var transactionDate = Date()

    @State private var categories: [TransactionCategory] = []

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
                }
                Section("Date") {
                    DatePicker(
                        "Transaction Date",
                        selection: $transactionDate,
                        displayedComponents: .date
                    )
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
        }
    }
}

#Preview {
    AddTransactionView()
}
