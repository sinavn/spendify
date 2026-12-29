import SwiftUI

struct EditTransactionSheetView: View {
    let transaction: BudgetTransaction
    let onSave: @MainActor (BudgetTransaction) async throws -> Void

    @AppStorage(DemoData.storageKey) private var demo = false
    @Environment(\.dismiss) private var dismiss

    @State private var title: String
    @State private var amount: String
    @State private var type: TransactionType
    @State private var bank: TransactionBank
    @State private var date: Date
    @State private var errorMessage = ""
    @State private var saving = false
    @State private var showError = false

    init(transaction: BudgetTransaction, onSave: @escaping @MainActor (BudgetTransaction) async throws -> Void) {
        self.transaction = transaction
        self.onSave = onSave
        _title = State(initialValue: transaction.name)
        _amount = State(initialValue: "\(transaction.amount)")
        _type = State(initialValue: transaction.type)
        _bank = State(initialValue: transaction.bank)
        _date = State(initialValue: transaction.date)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                TransactionFields(title: $title, amount: $amount, type: $type, bank: $bank, date: $date)
                if transaction.balanceAfterTransaction != nil && bank != transaction.bank {
                    Text("Changing the bank removes the original balance from this transaction.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .pageBackground()
            .scrollDismissesKeyboard(.interactively)
            .entryTitle(demo ? "Edit demo entry" : "Edit entry", leading: .cancel) {
                Button(action: save) {
                    Image(systemName: "checkmark").consoleKey()
                }
                .accessibilityLabel("Save")
            }
            .disabled(saving)
            .interactiveDismissDisabled(saving)
            .onChange(of: showError) { _, showing in if showing { Tactile.notify(.error) } }
            .alert("Could Not Save", isPresented: $showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
        }
        .presentationDragIndicator(.visible)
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
            balanceAfterTransaction: bank == transaction.bank ? transaction.balanceAfterTransaction : nil,
            rawSMS: transaction.rawSMS
        )

        guard !saving else { return }
        saving = true
        Task {
            defer { saving = false }
            do {
                try await onSave(updated)
                Tactile.notify(.success)
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
                showError = true
            }
        }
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
