import SwiftUI

struct TransactionDetailView: View {
    let item: HistoryRowViewData
    let store: TransactionStore
    let onTransactionsChanged: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var editingTransaction: BudgetTransaction?
    @State private var showDeleteConfirmation = false

    var body: some View {
        Form {
            Section("Summary") {
                LabeledContent("Type", value: item.typeLabel)
                LabeledContent("Bank", value: item.bankLabel)
                LabeledContent("Amount", value: item.amountText)
                LabeledContent("Balance After", value: item.balanceAfterText ?? "Not available")
            }

            Section("Timing") {
                LabeledContent("Date", value: item.detailDateText)
                LabeledContent("Time", value: item.timeText)
            }

            if let rawSMS = item.rawSMS, !rawSMS.isEmpty {
                Section("Raw Received SMS") {
                    Text(rawSMS)
                        .font(.footnote)
                        .textSelection(.enabled)
                }
            }

        }
        .navigationTitle(item.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(role: .destructive) {
                    showDeleteConfirmation = true
                } label: {
                    Label("Delete", systemImage: "trash")
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    editingTransaction = store.transaction(id: item.id)
                } label: {
                    Label("Edit", systemImage: "pencil")
                }
            }
        }
        .alert("Delete Transaction?", isPresented: $showDeleteConfirmation) {
            Button("Delete", role: .destructive) {
                store.delete(id: item.id)
                onTransactionsChanged()
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This action cannot be undone.")
        }
        .sheet(item: $editingTransaction) { transaction in
            EditTransactionSheetView(transaction: transaction) { updated in
                store.update(updated)
                onTransactionsChanged()
                dismiss()
            }
        }
    }
}

#Preview {
    NavigationStack {
        TransactionDetailView(
            item: HistoryRowViewData(
                id: UUID(),
                name: "Cafe Mornings",
                bank: .saman,
                bankLabel: "Saman",
                type: .expense,
                balanceAfterText: "426,506,482 ریال",
                rawSMS: """
                بانک سامان
                برداشت مبلغ 1,240,000 خريدکالا
                1404/11/22
                09:14:00
                """,
                amountText: "-1,240,000 ریال",
                dateText: "Today",
                detailDateText: "September 18, 2025",
                timeText: "09:14",
                typeLabel: "Expense",
                iconName: "arrow.up.circle.fill"
            ),
            store: TransactionStore(),
            onTransactionsChanged: {}
        )
    }
}
