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
