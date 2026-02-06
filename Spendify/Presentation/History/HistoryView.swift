import SwiftUI

struct HistoryView: View {
    @ObservedObject var viewModel: HistoryViewModel
    let store: TransactionStore
    let onAddTap: () -> Void
    let onTransactionsChanged: () -> Void
    @State private var selectedBankFilter: TransactionBank?
    @State private var editingTransaction: BudgetTransaction?

    var body: some View {
        List {
            Section {
                historyRows
            }
        }
        .navigationTitle(viewModel.viewData.title)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Menu {
                    Button {
                        selectedBankFilter = nil
                    } label: {
                        Label("All", systemImage: selectedBankFilter == nil ? "checkmark" : "circle")
                    }

                    ForEach(availableBanks, id: \.rawValue) { bank in
                        Button {
                            selectedBankFilter = bank
                        } label: {
                            Label(bank.label, systemImage: selectedBankFilter == bank ? "checkmark" : "circle")
                        }
                    }
                } label: {
                    Label("Filter", systemImage: "line.3.horizontal.decrease.circle")
                }
            }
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

    @ViewBuilder
    private var historyRows: some View {
        if filteredRows.isEmpty {
            ContentUnavailableView("No transactions", systemImage: "tray")
        } else {
            ForEach(filteredRows) { row in
                NavigationLink(
                    destination: TransactionDetailView(
                        item: row,
                        store: store,
                        onTransactionsChanged: onTransactionsChanged
                    )
                ) {
                    HistoryRowView(item: row)
                }
                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                    Button(role: .destructive) {
                        store.delete(id: row.id)
                        onTransactionsChanged()
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }

                    Button {
                        editingTransaction = store.transaction(id: row.id)
                    } label: {
                        Label("Edit", systemImage: "pencil")
                    }
                    .tint(.blue)
                }
            }
        }
    }

    private var filteredRows: [HistoryRowViewData] {
        guard let selectedBankFilter else {
            return viewModel.viewData.rows
        }

        return viewModel.viewData.rows.filter { $0.bank == selectedBankFilter }
    }

    private var availableBanks: [TransactionBank] {
        let bankSet = Set(viewModel.viewData.rows.map(\.bank))
        return TransactionBank.filterableCases.filter { bankSet.contains($0) }
    }
}

#Preview {
    NavigationStack {
        HistoryView(
            viewModel: HistoryViewModel(store: TransactionStore()),
            store: TransactionStore(),
            onAddTap: {},
            onTransactionsChanged: {}
        )
    }
}
