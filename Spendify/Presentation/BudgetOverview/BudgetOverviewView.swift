import SwiftUI

struct BudgetOverviewView: View {
    @ObservedObject var viewModel: BudgetOverviewViewModel
    let store: TransactionStore
    let onAddTap: () -> Void
    let onTransactionsChanged: () -> Void
    @State private var editingTransaction: BudgetTransaction?

    var body: some View {
        List {
            Section("Totals") {
                LabeledContent("Spent", value: viewModel.viewData.spentText)
                LabeledContent("Income", value: viewModel.viewData.incomeText)
                LabeledContent("Transfers", value: viewModel.viewData.transferText)
                LabeledContent("Balance", value: viewModel.viewData.balanceText)
            }

            Section("Bank Balances") {
                if viewModel.viewData.bankBalances.isEmpty {
                    Text("No bank balance detected from SMS yet.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(viewModel.viewData.bankBalances) { card in
                                BankBalanceCardView(item: card)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }
            }

            Section("Recent") {
                if viewModel.viewData.transactions.isEmpty {
                    ContentUnavailableView("No transactions", systemImage: "tray")
                } else {
                    ForEach(viewModel.viewData.transactions.prefix(10)) { item in
                        TransactionRowView(item: item)
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    store.delete(id: item.id)
                                    onTransactionsChanged()
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }

                                Button {
                                    editingTransaction = store.transaction(id: item.id)
                                } label: {
                                    Label("Edit", systemImage: "pencil")
                                }
                                .tint(.blue)
                            }
                    }
                }
            }
        }
        .navigationTitle(viewModel.viewData.title)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: onAddTap) {
                    Label("Add", systemImage: "plus")
                }
            }
        }
        .onAppear(perform: viewModel.load)
        .sheet(item: $editingTransaction) { transaction in
            EditTransactionSheetView(transaction: transaction) { updated in
                store.update(updated)
                onTransactionsChanged()
            }
        }
    }
}

private struct BankBalanceCardView: View {
    let item: BankBalanceViewData

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(item.bankLabel)
                .font(.caption)
                .foregroundStyle(.secondary)

            Text(item.balanceText)
                .font(.headline)
                .lineLimit(1)
                .minimumScaleFactor(0.75)

            Text("Updated \(item.updatedAtText)")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .padding(12)
        .frame(width: 210, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

#Preview {
    NavigationStack {
        BudgetOverviewView(
            viewModel: BudgetOverviewViewModel(store: TransactionStore()),
            store: TransactionStore(),
            onAddTap: {},
            onTransactionsChanged: {}
        )
    }
}
