import Foundation

struct BudgetOverviewViewData {
    let title: String
    let balanceText: String
    let incomeText: String
    let spentText: String
    let transferText: String
    let bankBalances: [BankBalanceViewData]
    let transactions: [TransactionViewData]

    static let empty = BudgetOverviewViewData(
        title: "Overview",
        balanceText: "0",
        incomeText: "0",
        spentText: "0",
        transferText: "0",
        bankBalances: [],
        transactions: []
    )
}

struct BankBalanceViewData: Identifiable {
    let bank: TransactionBank
    let bankLabel: String
    let balanceText: String
    let updatedAtText: String
    var id: TransactionBank { bank }
}

struct TransactionViewData: Identifiable {
    let id: UUID
    let name: String
    let type: TransactionType
    let typeLabel: String
    let bankLabel: String
    let amountText: String
    let timeText: String
    let iconName: String
}
