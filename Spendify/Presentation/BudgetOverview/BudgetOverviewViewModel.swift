import Foundation
import SwiftUI

final class BudgetOverviewViewModel: ObservableObject {
    @Published private(set) var viewData: BudgetOverviewViewData = .empty

    private let store: TransactionStore
    private let currencyFormatter: CurrencyFormatter

    init(
        store: TransactionStore,
        currencyFormatter: CurrencyFormatter = CurrencyFormatter()
    ) {
        self.store = store
        self.currencyFormatter = currencyFormatter

        load()
    }

    func load() {
        store.reload()
        let appCalendar = AppCalendar.current
        viewData = map(transactions: store.transactions, appCalendar: appCalendar)
    }

    private func map(transactions: [BudgetTransaction], appCalendar: AppCalendar) -> BudgetOverviewViewData {
        let calendar = appCalendar.calendar
        let timeFormatter = makeTimeFormatter(for: appCalendar)
        let shortDateFormatter = makeShortDateFormatter(for: appCalendar)
        let bankBalanceUpdatedAtFormatter = makeBankBalanceUpdatedAtFormatter(for: appCalendar)
        let now = Date()
        let sortedTransactions = transactions.sorted { $0.date > $1.date }

        let incomeTotal = sum(for: .income, in: sortedTransactions)
        let spentTotal = sum(for: .expense, in: sortedTransactions)
        let transferTotal = sum(for: .transfer, in: sortedTransactions)
        let balance = incomeTotal - spentTotal
        let bankBalances = makeBankBalances(
            from: sortedTransactions,
            updatedAtFormatter: bankBalanceUpdatedAtFormatter
        )

        let rows = sortedTransactions.map { item in
            TransactionViewData(
                id: item.id,
                name: item.name,
                typeLabel: item.type.label,
                bankLabel: item.bank.label,
                amountText: formattedAmount(for: item),
                timeText: timeLabel(
                    for: item.date,
                    now: now,
                    appCalendar: appCalendar,
                    calendar: calendar,
                    timeFormatter: timeFormatter,
                    shortDateFormatter: shortDateFormatter
                ),
                iconName: item.type.iconName
            )
        }

        return BudgetOverviewViewData(
            title: "Overview",
            balanceText: currencyFormatter.string(from: balance),
            incomeText: currencyFormatter.string(from: incomeTotal),
            spentText: currencyFormatter.string(from: spentTotal),
            transferText: currencyFormatter.string(from: transferTotal),
            bankBalances: bankBalances,
            transactions: rows
        )
    }

    private func makeBankBalances(
        from transactions: [BudgetTransaction],
        updatedAtFormatter: DateFormatter
    ) -> [BankBalanceViewData] {
        let supportedBanks: [TransactionBank] = [.saman, .blu, .mellat, .resalat]
        var latestByBank: [TransactionBank: BudgetTransaction] = [:]

        for transaction in transactions {
            guard supportedBanks.contains(transaction.bank),
                  transaction.balanceAfterTransaction != nil,
                  latestByBank[transaction.bank] == nil else {
                continue
            }

            latestByBank[transaction.bank] = transaction
        }

        return supportedBanks.compactMap { bank in
            guard let transaction = latestByBank[bank],
                  let balanceAfter = transaction.balanceAfterTransaction else {
                return nil
            }

            return BankBalanceViewData(
                bank: bank,
                bankLabel: bank.label,
                balanceText: currencyFormatter.string(from: balanceAfter),
                updatedAtText: updatedAtFormatter.string(from: transaction.date)
            )
        }
    }

    private func sum(for type: TransactionType, in transactions: [BudgetTransaction]) -> Double {
        transactions
            .filter { $0.type == type }
            .reduce(0) { $0 + $1.amount }
    }

    private func formattedAmount(for transaction: BudgetTransaction) -> String {
        let amount = currencyFormatter.string(from: transaction.amount)
        switch transaction.type {
        case .expense:
            return "-\(amount)"
        case .income:
            return "+\(amount)"
        case .transfer:
            return amount
        }
    }

    private func timeLabel(
        for date: Date,
        now: Date,
        appCalendar: AppCalendar,
        calendar: Calendar,
        timeFormatter: DateFormatter,
        shortDateFormatter: DateFormatter
    ) -> String {
        if calendar.isDate(date, inSameDayAs: now) {
            return timeFormatter.string(from: date)
        }

        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now),
           calendar.isDate(date, inSameDayAs: yesterday) {
            return appCalendar.yesterdayLabel
        }

        return shortDateFormatter.string(from: date)
    }

    private func makeTimeFormatter(for appCalendar: AppCalendar) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.calendar = appCalendar.calendar
        formatter.locale = Locale(identifier: appCalendar.localeIdentifier)
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter
    }

    private func makeShortDateFormatter(for appCalendar: AppCalendar) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.calendar = appCalendar.calendar
        formatter.locale = Locale(identifier: appCalendar.localeIdentifier)
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }

    private func makeBankBalanceUpdatedAtFormatter(for appCalendar: AppCalendar) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.calendar = appCalendar.calendar
        formatter.locale = Locale(identifier: appCalendar.localeIdentifier)
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        return formatter
    }
}
