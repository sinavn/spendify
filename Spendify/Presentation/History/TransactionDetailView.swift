import SwiftUI

struct TransactionDetailView: View {
    @Environment(\.hideAmounts) private var hidden
    let item: HistoryRowViewData
    let store: TransactionStore
    @Environment(\.dismiss) private var dismiss
    @State private var editingTransaction: BudgetTransaction?
    @State private var showDeleteConfirmation = false

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                VStack(spacing: 12) {
                    Image(systemName: item.type.arrow)
                        .font(.title2).foregroundStyle(item.type.color)
                        .frame(width: 48, height: 48).consolePill()
                    Text(item.name).font(item.name.ledgerFont(.title3.bold(), size: 21, relativeTo: .title3)).multilineTextAlignment(.center)
                    MoneyText(value: item.amountText, font: .largeTitle.bold(), size: 36)
                    ConsoleLabel(item.typeLabel)
                }
                .padding(.horizontal, 20).padding(.top, 10).padding(.bottom, 24)
                .consoleHeader()
                VStack(spacing: 18) {
                    VStack(spacing: 16) {
                        field("Bank", item.bankLabel)
                        if let balance = item.balanceAfterText {
                            Divider()
                            field("Balance after", hidden ? "••••••" : balance)
                        }
                        Divider()
                        field("Date", item.detailDateText)
                        Divider()
                        field("Time", item.timeText)
                    }
                    .padding(18)
                    .panel()

                    if !hidden, let rawSMS = item.rawSMS, !rawSMS.isEmpty {
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Bank SMS").font(.headline.monospaced())
                                .font(.headline)
                                .foregroundStyle(Color.brand)
                            Text(rawSMS)
                                .font(rawSMS.ledgerFont(.body))
                                .multilineTextAlignment(.trailing)
                                .lineSpacing(5)
                                .textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .trailing)
                                .environment(\.layoutDirection, .leftToRight)
                        }
                        .padding(18)
                        .panel()
                    }
                    Button("Delete transaction", systemImage: "trash", role: .destructive) {
                        showDeleteConfirmation = true
                    }
                    .padding(.vertical, 8)
                }
                .frame(maxWidth: 640)
                .padding(18)
            }
        }
        .pageBackground()
        .entryTitle("Entry", leading: .back) {
            Button { editingTransaction = store.transaction(id: item.id) } label: {
                Image(systemName: "pencil").consoleKey()
            }
            .accessibilityLabel("Edit transaction")
        }
        .alert("Delete Transaction?", isPresented: $showDeleteConfirmation) {
            Button("Delete", role: .destructive) {
                store.delete(id: item.id) { dismiss() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This action cannot be undone.")
        }
        .sheet(item: $editingTransaction) { transaction in
            EditTransactionSheetView(transaction: transaction) { updated in
                try await store.persistence.update(updated)
                dismiss()
            }
        }
    }
    private func field(_ title: String, _ value: String) -> some View {
        LabeledContent {
            Text(value).font(value.ledgerFont(.subheadline.weight(.medium), size: 16)).foregroundStyle(.primary)
        } label: {
            Text(title.uppercased()).foregroundStyle(.secondary)
        }
        .font(.subheadline)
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
            store: TransactionStore()
        )
    }
}
