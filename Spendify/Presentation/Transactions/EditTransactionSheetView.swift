import SwiftUI

struct EditTransactionSheetView: View {
    let transaction: BudgetTransaction
    let onSave: (BudgetTransaction) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var title: String
    @State private var amount: String
    @State private var type: TransactionType
    @State private var bank: TransactionBank
    @State private var date: Date
    @State private var errorMessage = ""
    @State private var showError = false

    init(transaction: BudgetTransaction, onSave: @escaping (BudgetTransaction) -> Void) {
        self.transaction = transaction
        self.onSave = onSave
        _title = State(initialValue: transaction.name)
        _amount = State(initialValue: String(Int(transaction.amount)))
        _type = State(initialValue: transaction.type)
        _bank = State(initialValue: transaction.bank)
        _date = State(initialValue: transaction.date)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Edit") {
                    TextField("Title", text: $title)
                    TextField("Amount", text: $amount)
                        .keyboardType(.decimalPad)

                    Picker("Type", selection: $type) {
                        ForEach(TransactionType.allCases, id: \.rawValue) { type in
                            Text(type.label).tag(type)
                        }
                    }

                    Picker("Bank", selection: $bank) {
                        ForEach(TransactionBank.manualSelectableCases, id: \.rawValue) { bank in
                            Text(bank.label).tag(bank)
                        }
                    }

                    DatePicker("Date", selection: $date)
                }
            }
            .navigationTitle("Edit Transaction")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                }
            }
            .alert("Could Not Save", isPresented: $showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
        }
    }

    private func save() {
        guard let parsedAmount = TransactionInputParser.parseAmount(amount), parsedAmount > 0 else {
            errorMessage = "Enter a valid amount."
            showError = true
            return
        }

        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let updated = BudgetTransaction(
            id: transaction.id,
            name: trimmedTitle.isEmpty ? type.label : trimmedTitle,
            amount: parsedAmount,
            date: date,
            type: type,
            bank: bank,
            balanceAfterTransaction: transaction.balanceAfterTransaction,
            rawSMS: transaction.rawSMS
        )

        onSave(updated)
        dismiss()
    }
}

#Preview {
    EditTransactionSheetView(
        transaction: BudgetTransaction(
            name: "Expense",
            amount: 100_000,
            date: Date(),
            type: .expense,
            bank: .manual
        ),
        onSave: { _ in }
    )
}
