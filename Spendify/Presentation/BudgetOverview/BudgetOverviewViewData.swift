import Foundation

struct BudgetOverviewViewData {
    let title: String
    let balanceText: String
    let incomeText: String
    let spentText: String
    let transferText: String
    let bankBalances: [BankBalanceViewData]
    let transactions: [HistoryRowViewData]

    func amount(for scope: ActivityScope) -> String? {
        switch scope {
        case .bank(let bank): bankBalances.first { $0.bank == bank }?.balanceText
        case .metric(.income): incomeText
        case .metric(.expense): spentText
        case .metric(.transfer): transferText
        }
    }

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
    let balance: Decimal
    let balanceText: String
    let updatedAtText: String
    var id: TransactionBank { bank }
}
