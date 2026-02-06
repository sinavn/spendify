import SwiftUI

struct HistoryView: View {
    @ObservedObject var viewModel: HistoryViewModel
    let onAddTap: () -> Void

    var body: some View {
        List {
            Section {
                historyRows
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

    @ViewBuilder
    private var historyRows: some View {
        if viewModel.viewData.rows.isEmpty {
            ContentUnavailableView("No transactions", systemImage: "tray")
        } else {
            ForEach(viewModel.viewData.rows) { row in
                NavigationLink(destination: TransactionDetailView(item: row)) {
                    HistoryRowView(item: row)
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        HistoryView(
            viewModel: HistoryViewModel(store: TransactionStore()),
            onAddTap: {}
        )
    }
}
