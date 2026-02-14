import SwiftUI

struct TransactionRowView: View {
    let item: TransactionViewData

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
    TransactionRowView(
        item: TransactionViewData(
            id: UUID(),
            name: "Cafe Mornings",
            type: .expense,
            typeLabel: "Expense",
            bankLabel: "Saman",
            amountText: "-1,240,000 ریال",
            timeText: "09:14",
            iconName: "arrow.up.circle.fill"
        )
    )
    .padding()
}
