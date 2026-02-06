import SwiftUI

struct BudgetOverviewView: View {
    @ObservedObject var viewModel: BudgetOverviewViewModel
    let onAddTap: () -> Void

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
    }
}

#Preview {
    NavigationStack {
        BudgetOverviewView(
            viewModel: BudgetOverviewViewModel(store: TransactionStore()),
            onAddTap: {}
        )
    }
}
