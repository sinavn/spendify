import SwiftUI

struct TransactionDetailView: View {
    let item: HistoryRowViewData

    var body: some View {
        Form {
            Section("Summary") {
                LabeledContent("Type", value: item.typeLabel)
                LabeledContent("Bank", value: item.bankLabel)
                LabeledContent("Amount", value: item.amountText)
            }

            Section("Timing") {
                LabeledContent("Date", value: item.detailDateText)
                LabeledContent("Time", value: item.timeText)
            }

            Section("Notes") {
                Text("Add context or tags to this transaction when you connect a data source.")
            }
        }
        .navigationTitle(item.name)
        .navigationBarTitleDisplayMode(.inline)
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
                amountText: "-1,240,000 ریال",
                dateText: "Today",
                detailDateText: "September 18, 2025",
                timeText: "09:14",
                typeLabel: "Expense",
                iconName: "arrow.up.circle.fill"
            )
        )
    }
}
