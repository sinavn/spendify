import SwiftUI

struct TransactionRowView: View {
    let item: TransactionViewData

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
    TransactionRowView(
        item: TransactionViewData(
            id: UUID(),
            name: "Cafe Mornings",
            typeLabel: "Expense",
            bankLabel: "Saman",
            amountText: "-1,240,000 ریال",
            timeText: "09:14",
            iconName: "arrow.up.circle.fill"
        )
    )
    .padding()
}
