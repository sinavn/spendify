import SwiftUI

struct HistoryRowView: View, Equatable {
    let item: HistoryRowViewData

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: item.iconName)
                .foregroundStyle(iconColor)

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

    private var iconColor: Color {
        switch item.type {
        case .income:
            return .green
        case .expense, .transfer:
            return Color(red: 1.0, green: 0.25, blue: 0.2)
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
