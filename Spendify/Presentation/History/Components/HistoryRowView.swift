import SwiftUI

struct HistoryRowView: View, Equatable {
    let item: HistoryRowViewData

    var body: some View {
        TransactionRowView(item: item)
    }
}

#Preview {
    HistoryRowView(
        item: HistoryRowViewData(
            id: UUID(),
            name: "Cafe Mornings",
            bank: .saman,
            bankLabel: "Saman",
            type: .expense,
            balanceAfterText: "426,506,482 ریال",
            rawSMS: nil,
            amountText: "-1,240,000 ریال",
            dateText: "Today",
            detailDateText: "September 18, 2025",
            timeText: "09:14",
            typeLabel: "Expense",
            iconName: "arrow.up.circle.fill"
        )
    )
}
