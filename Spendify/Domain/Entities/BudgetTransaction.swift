import Foundation

enum TransactionType: String, Codable, CaseIterable {
    case expense
    case income
    case transfer
}

struct BudgetTransaction: Identifiable, Codable {
    let id: UUID
    let name: String
    let amount: Double
    let date: Date
    let type: TransactionType

    init(id: UUID = UUID(), name: String, amount: Double, date: Date, type: TransactionType) {
        self.id = id
        self.name = name
        self.amount = amount
        self.date = date
        self.type = type
    }
}

extension TransactionType {
    var label: String {
        switch self {
        case .expense:
            return "Expense"
        case .income:
            return "Income"
        case .transfer:
            return "Transfer"
        }
    }

    var iconName: String {
        switch self {
        case .expense:
            return "arrow.up.circle.fill"
        case .income:
            return "arrow.down.circle.fill"
        case .transfer:
            return "arrow.left.arrow.right.circle.fill"
        }
    }
}
