import SwiftUI

struct BudgetOverviewView: View {
    @ObservedObject var viewModel: BudgetOverviewViewModel
    let store: TransactionStore
    let onAddTap: () -> Void
    let onTransactionsChanged: () -> Void
    @State private var editingTransaction: BudgetTransaction?
    @State private var showingTotalsPeriodDialog = false

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 20) {
                totalsSection
                bankBalancesSection
                recentSection
            }
            .padding(.top, 12)
            .padding(.bottom, 24)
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
        .confirmationDialog(
            "Totals Period",
            isPresented: $showingTotalsPeriodDialog,
            titleVisibility: .visible
        ) {
            ForEach(OverviewTotalsPeriod.allCases) { period in
                Button(period.label) {
                    viewModel.selectTotalsPeriod(period)
                }
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private var totalsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Totals")
                    .font(.headline)
                Spacer()
                Text(viewModel.selectedTotalsPeriod.label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Button {
                    showingTotalsPeriodDialog = true
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.subheadline)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Change totals period")
            }
            .padding(.horizontal, 16)

            VStack(spacing: 10) {
                totalsRow(title: "Spent", value: viewModel.viewData.spentText)
                totalsRow(title: "Income", value: viewModel.viewData.incomeText)
                totalsRow(title: "Transfers", value: viewModel.viewData.transferText)
                totalsRow(title: "Balance", value: viewModel.viewData.balanceText)
            }
            .padding(.horizontal, 16)
        }
    }

    private var bankBalancesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Bank Balances")
                .font(.headline)
                .padding(.horizontal, 16)

            if viewModel.viewData.bankBalances.isEmpty {
                Text("No bank balance detected from SMS yet.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 16)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(Array(viewModel.viewData.bankBalances.enumerated()), id: \.element.id) { index, card in
                            BankBalanceCardView(item: card)
                                .padding(.leading, index == 0 ? 16 : 0)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }

    @ViewBuilder
    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Recent")
                .font(.headline)
                .padding(.horizontal, 16)

            if viewModel.viewData.transactions.isEmpty {
                ContentUnavailableView("No transactions", systemImage: "tray")
                    .frame(maxWidth: .infinity)
            } else {
                VStack(spacing: 8) {
                    ForEach(viewModel.viewData.transactions.prefix(10)) { item in
                        TransactionRowView(item: item)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(Color(.secondarySystemBackground))
                            )
                            .padding(.horizontal, 16)
                            .contextMenu {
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
                            }
                    }
                }
            }
        }
    }

    private func totalsRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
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
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.8)
        )
        .shadow(color: .black.opacity(0.06), radius: 8, x: 0, y: 3)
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
