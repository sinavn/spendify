import SwiftUI

struct HistoryView: View {
    @ObservedObject var viewModel: HistoryViewModel
    let store: TransactionStore
    var entryNamespace: Namespace.ID? = nil
    @Namespace private var transactions
    let onAddTap: () -> Void
    @Namespace private var bankSelection
    @State private var editingTransaction: BudgetTransaction?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        List {
            VStack(alignment: .leading, spacing: 14) {
                ConsoleLabel("Transactions")
                    .padding(.horizontal, 20)
                ScrollView(.horizontal) {
                    HStack(spacing: 8) {
                        filter(nil)
                        ForEach(viewModel.viewData.availableBanks, id: \.self) { filter($0) }
                    }
                    .padding(.horizontal, 20)
                }
                .scrollIndicators(.hidden)
            }
            .padding(.top, 12)
            .padding(.bottom, 23)
            .consoleHeader()
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets())
            ForEach(viewModel.viewData.sections) { section in
                Section {
                    ForEach(section.rows) { row in
                        historyRow(for: row)
                    }
                    .listRowBackground(Color.page)
                } header: {
                    Text(section.title)
                        .font(section.title.ledgerFont(.headline))
                        .foregroundStyle(.primary)
                        .textCase(nil)
                        .listRowInsets(EdgeInsets(top: 4, leading: 18, bottom: 10, trailing: 0))
                }
            }
        }
        .listStyle(.plain)
        .contentMargins(.top, 0, for: .scrollContent)

        .pageBackground()
        .overlay {
            if viewModel.viewData.sections.isEmpty {
                ContentUnavailableView {
                    Label("No transactions", systemImage: "tray")
                } actions: {
                    if viewModel.selectedBankFilter != nil {
                        Button("Show all banks") { viewModel.selectBank(nil) }
                    } else {
                        Button("Add a transaction", action: onAddTap).buttonStyle(KeyPress())
                    }
                }
            }
        }
        .selectionPulse(viewModel.selectedBankFilter)
        .animation(reduceMotion ? nil : .snappy, value: viewModel.selectedBankFilter)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: viewModel.viewData.sections.first?.rows.first?.id)
        .navigationDestination(for: HistoryRowViewData.self) { row in
            TransactionDetailView(item: row, store: store)
                .cardZoom(row.id, in: transactions)
        }
        .entryTitle("History") {
            Button(action: onAddTap) { Image(systemName: "plus").consoleKey() }
                .matchedTransitionSource(id: "historyAdd", in: entryNamespace ?? transactions)
                .accessibilityLabel("Add transaction")
        }
        .sheet(item: $editingTransaction) { transaction in
            EditTransactionSheetView(transaction: transaction) { updated in
                try await store.persistence.update(updated)
            }
        }
    }

    private func filter(_ bank: TransactionBank?) -> some View {
        let selected = bank == viewModel.selectedBankFilter
        return Button {
            viewModel.selectBank(bank)
        } label: {
            HStack(spacing: 6) {
                if let bank {
                    if TransactionBank.supportedBalanceBanks.contains(bank) {
                        BankMark(bank: bank).frame(width: 26, height: 26)
                    } else {
                        Rectangle().fill(selected ? Color.ink : bank.color).frame(width: 8, height: 8)
                    }
                }
                Text(bank?.label ?? "All banks")
            }
            .font(.system(.subheadline, design: .monospaced, weight: .semibold))
            .padding(.horizontal, 16)
            .frame(minHeight: 42)
            .foregroundStyle(selected ? Color.ink : Color.paper)
            .background {
                if selected {
                    Capsule().fill(Color.paper).matchedGeometryEffect(id: "bank", in: bankSelection)
                }
            }
            .consolePill()
        }
        .buttonStyle(KeyPress())
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func historyRow(for row: HistoryRowViewData) -> some View {
        NavigationLink(value: row) {
            HistoryRowView(item: row)
                .equatable()
        }
        .matchedTransitionSource(id: row.id, in: transactions)
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                store.delete(id: row.id)
            } label: {
                Label("Delete", systemImage: "trash")
            }

            Button {
                editingTransaction = store.transaction(id: row.id)
            } label: {
                Label("Edit", systemImage: "pencil")
            }
            .tint(.brand)
        }
    }

}

#Preview {
    let store = TransactionStore()
    NavigationStack {
        HistoryView(
            viewModel: HistoryViewModel(store: store),
            store: store,
            onAddTap: {}
        )
    }
}
