import Combine
import Foundation
import SwiftUI

enum OverviewTotalsPeriod: String, CaseIterable, Identifiable {
    case thisMonth
    case last30Days
    case thisYear
    case allTime

    var id: String { rawValue }

    var label: String {
        switch self {
        case .thisMonth:
            return "This Month"
        case .last30Days:
            return "Last 30 Days"
        case .thisYear:
            return "This Year"
        case .allTime:
            return "All Time"
        }
    }
}

@MainActor
final class BudgetOverviewViewModel: ObservableObject {
    @Published private(set) var viewData: BudgetOverviewViewData = .empty
    @Published private(set) var selectedTotalsPeriod: OverviewTotalsPeriod = .thisMonth

    private let store: TransactionStore
    private var subscription: AnyCancellable?
    private var rendering: Task<Void, Never>?

    init(store: TransactionStore) {
        self.store = store
        subscription = store.$transactions.sink { [weak self] rows in
            self?.render(rows)
        }
    }

    func load() {
        render(store.transactions)
    }

    func selectTotalsPeriod(_ period: OverviewTotalsPeriod) {
        guard selectedTotalsPeriod != period else { return }
        selectedTotalsPeriod = period
        load()
    }

    private func render(_ rows: [BudgetTransaction]) {
        rendering?.cancel()
        let period = selectedTotalsPeriod
        rendering = Task { [weak self] in
            guard !Task.isCancelled else { return }
            let data = await BudgetOverviewRenderer.render(rows, period: period)
            guard !Task.isCancelled else { return }
            self?.viewData = data
        }
    }
}

struct BudgetOverviewRenderer {
    private let currencyFormatter = CurrencyFormatter()
    private let formatters = AppFormatters()

    static func render(_ rows: [BudgetTransaction], period: OverviewTotalsPeriod) async -> BudgetOverviewViewData {
        Self().map(transactions: rows, appCalendar: .current, selectedTotalsPeriod: period)
    }

    private func map(transactions: [BudgetTransaction], appCalendar: AppCalendar, selectedTotalsPeriod: OverviewTotalsPeriod) -> BudgetOverviewViewData {
        let calendar = appCalendar.calendar
        let now = Date()
        let range = totalsDateRange(period: selectedTotalsPeriod, now: now, calendar: calendar)
        var latestBalanceByBank: [TransactionBank: BudgetTransaction] = [:]
        let supportedBanks = Set(TransactionBank.supportedBalanceBanks)

        var incomeTotal: Decimal = 0
        var spentTotal: Decimal = 0
        var transferTotal: Decimal = 0

        for transaction in transactions {
            // A balance is a snapshot, even when the bank had no activity this period.
            guard transaction.date <= range.upperBound else { continue }
            if transaction.balanceAfterTransaction != nil, supportedBanks.contains(transaction.bank),
               latestBalanceByBank[transaction.bank] == nil {
                latestBalanceByBank[transaction.bank] = transaction
            }
            if transaction.date < range.lowerBound {
                if latestBalanceByBank.count == supportedBanks.count { break }
                continue
            }
            switch transaction.type {
            case .income:
                incomeTotal += transaction.amount
            case .expense:
                spentTotal += transaction.amount
            case .transfer:
                transferTotal += transaction.amount
            }
        }

        let balance = computedBalance(
            latestByBank: latestBalanceByBank,
            fallbackIncomeTotal: incomeTotal,
            fallbackSpentTotal: spentTotal
        )
        let bankBalances = makeBankBalances(
            from: latestBalanceByBank,
            appCalendar: appCalendar
        )

        let rows = transactions.prefix(10).map { item in
            HistoryRowViewData(
                id: item.id,
                name: item.name,
                bank: item.bank,
                bankLabel: item.bank.label,
                type: item.type,
                balanceAfterText: item.balanceAfterTransaction.map { currencyFormatter.string(from: $0) },
                rawSMS: item.rawSMS,
                amountText: currencyFormatter.signedAmountText(for: item),
                dateText: calendar.isDate(item.date, inSameDayAs: now)
                    ? formatters.timeText(item.date, appCalendar: appCalendar)
                    : formatters.relativeDayText(
                        item.date,
                        now: now,
                        appCalendar: appCalendar
                    ) { formatters.shortDateText($0, appCalendar: appCalendar) },
                detailDateText: formatters.detailDateText(item.date, appCalendar: appCalendar),
                timeText: formatters.timeText(item.date, appCalendar: appCalendar),
                typeLabel: item.type.label,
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

    func totalsDateRange(
        period: OverviewTotalsPeriod,
        now: Date,
        calendar: Calendar
    ) -> ClosedRange<Date> {
        let end = now

        let start: Date
        switch period {
        case .allTime:
            start = .distantPast
        case .last30Days:
            let firstDay = calendar.date(byAdding: .day, value: -29, to: end) ?? .distantPast
            start = calendar.startOfDay(for: firstDay)
        case .thisMonth:
            let year = calendar.component(.year, from: end)
            let month = calendar.component(.month, from: end)
            start = calendar.date(from: DateComponents(year: year, month: month, day: 1)) ?? .distantPast
        case .thisYear:
            let year = calendar.component(.year, from: end)
            start = calendar.date(from: DateComponents(year: year, month: 1, day: 1)) ?? .distantPast
        }

        return start...end
    }

    private func computedBalance(
        latestByBank: [TransactionBank: BudgetTransaction],
        fallbackIncomeTotal: Decimal,
        fallbackSpentTotal: Decimal
    ) -> Decimal {
        guard !latestByBank.isEmpty else {
            return fallbackIncomeTotal - fallbackSpentTotal
        }

        return latestByBank.values
            .compactMap(\.balanceAfterTransaction)
            .reduce(0, +)
    }

    private func makeBankBalances(
        from latestByBank: [TransactionBank: BudgetTransaction],
        appCalendar: AppCalendar
    ) -> [BankBalanceViewData] {
        TransactionBank.supportedBalanceBanks.compactMap { bank in
            guard let transaction = latestByBank[bank],
                  let balanceAfter = transaction.balanceAfterTransaction else {
                return nil
            }

            return BankBalanceViewData(
                bank: bank,
                bankLabel: bank.label,
                balance: balanceAfter,
                balanceText: currencyFormatter.string(from: balanceAfter),
                updatedAtText: formatters.dateTimeText(transaction.date, appCalendar: appCalendar)
            )
        }
    }
}
