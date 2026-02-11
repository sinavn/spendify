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
            if filteredSections.isEmpty {
                ContentUnavailableView("No transactions", systemImage: "tray")
            } else {
                ForEach(filteredSections) { section in
                    Section(section.title) {
                        ForEach(section.rows) { row in
                            historyRow(for: row)
                        }
                    }
                }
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
        .sheet(item: $editingTransaction) { transaction in
            EditTransactionSheetView(transaction: transaction) { updated in
                store.update(updated)
                onTransactionsChanged()
            }
        }
    }

    private func historyRow(for row: HistoryRowViewData) -> some View {
        NavigationLink(
            destination: TransactionDetailView(
                item: row,
                store: store,
                onTransactionsChanged: onTransactionsChanged
            )
        ) {
            HistoryRowView(item: row)
                .equatable()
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

    private var filteredSections: [HistoryDaySectionViewData] {
        guard let selectedBankFilter else {
            return viewModel.viewData.sections
        }

        return viewModel.viewData.sections.compactMap { section in
            let rows = section.rows.filter { $0.bank == selectedBankFilter }
            guard !rows.isEmpty else {
                return nil
            }

            return HistoryDaySectionViewData(title: section.title, rows: rows)
        }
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
