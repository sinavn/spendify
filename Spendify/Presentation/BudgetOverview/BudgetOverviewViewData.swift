import Foundation

struct BudgetOverviewViewData {
    let title: String
    let balanceText: String
    let incomeText: String
    let spentText: String
    let transferText: String
    let transactions: [TransactionViewData]

    static let empty = BudgetOverviewViewData(
        title: "Overview",
        balanceText: "0",
        incomeText: "0",
        spentText: "0",
        transferText: "0",
        transactions: []
    )
}

struct TransactionViewData: Identifiable {
    let id: UUID
    let name: String
    let typeLabel: String
    let bankLabel: String
    let amountText: String
    let timeText: String
    let iconName: String
}
