import SwiftUI

struct HistoryRowView: View, Equatable {
    let item: HistoryRowViewData

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: item.iconName)

            VStack(alignment: .leading, spacing: 4) {
                Text(item.name)
                Text("\(item.typeLabel) • \(item.bankLabel)")
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(item.amountText)
                Text(item.timeText)
            }
        }
    }
}

#Preview {
    HistoryRowView(
        item: HistoryRowViewData(
            id: UUID(),
            name: "Cafe Mornings",
            bank: .saman,
            bankLabel: "Saman",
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
