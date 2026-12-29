import SwiftUI

struct TransactionRowView: View {
    let item: HistoryRowViewData
    var recent = false
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        HStack(spacing: 12) {
            BadgeIcon(symbol: item.type.arrow, color: item.type.color, size: 42)
            let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(spacing: 10))
            layout {
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.name)
                        .font(item.name.ledgerFont(.body.weight(.medium)))
                        .lineLimit(2)
                    Text("\(item.bankLabel) · \(item.typeLabel)")
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                VStack(alignment: textSize.isAccessibilitySize ? .leading : .trailing, spacing: 4) {
                    MoneyText(value: item.amountText, font: .subheadline.bold(), size: 16)
                        .foregroundStyle(item.type == .income ? Color.brand : .primary)
                    Text(recent ? item.dateText : item.timeText)
                        .font((recent ? item.dateText : item.timeText).ledgerFont(.caption, size: 13, relativeTo: .caption))
                        .foregroundStyle(.secondary)
                }
                .layoutPriority(1)
            }
        }
        .padding(.vertical, 5)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
