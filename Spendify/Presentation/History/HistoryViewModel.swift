import Foundation
import SwiftUI

final class HistoryViewModel: ObservableObject {
    @Published private(set) var viewData: HistoryViewData = .empty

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
        let appCalendar = AppCalendar.current
        viewData = map(transactions: store.transactions, appCalendar: appCalendar)
    }

    private func map(transactions: [BudgetTransaction], appCalendar: AppCalendar) -> HistoryViewData {
        let listDateFormatter = makeListDateFormatter(for: appCalendar)
        let detailDateFormatter = makeDetailDateFormatter(for: appCalendar)
        let timeFormatter = makeTimeFormatter(for: appCalendar)
        let calendar = appCalendar.calendar
        let now = Date()

        let rows = transactions
            .sorted { $0.date > $1.date }
            .map { transaction in
                return HistoryRowViewData(
                    id: transaction.id,
                    name: transaction.name,
                    bank: transaction.bank,
                    bankLabel: transaction.bank.label,
                    type: transaction.type,
                    balanceAfterText: transaction.balanceAfterTransaction.map { currencyFormatter.string(from: $0) },
                    rawSMS: transaction.rawSMS,
                    amountText: formattedAmount(for: transaction),
                    dateText: dateLabel(for: transaction.date, now: now, appCalendar: appCalendar, formatter: listDateFormatter, calendar: calendar),
                    detailDateText: detailDateFormatter.string(from: transaction.date),
                    timeText: timeFormatter.string(from: transaction.date),
                    typeLabel: transaction.type.label,
                    iconName: transaction.type.iconName
                )
            }

        let sections = makeSections(from: rows)

        return HistoryViewData(title: "History", rows: rows, sections: sections)
    }

    private func makeSections(from rows: [HistoryRowViewData]) -> [HistoryDaySectionViewData] {
        var sections: [HistoryDaySectionViewData] = []

        for row in rows {
            if let lastIndex = sections.indices.last,
               sections[lastIndex].title == row.dateText {
                sections[lastIndex].rows.append(row)
            } else {
                sections.append(HistoryDaySectionViewData(title: row.dateText, rows: [row]))
            }
        }

        return sections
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

    private func dateLabel(
        for date: Date,
        now: Date,
        appCalendar: AppCalendar,
        formatter: DateFormatter,
        calendar: Calendar
    ) -> String {
        if calendar.isDate(date, inSameDayAs: now) {
            return appCalendar.todayLabel
        }

        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now),
           calendar.isDate(date, inSameDayAs: yesterday) {
            return appCalendar.yesterdayLabel
        }

        return formatter.string(from: date)
    }

    private func makeListDateFormatter(for appCalendar: AppCalendar) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.calendar = appCalendar.calendar
        formatter.locale = Locale(identifier: appCalendar.localeIdentifier)
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }

    private func makeDetailDateFormatter(for appCalendar: AppCalendar) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.calendar = appCalendar.calendar
        formatter.locale = Locale(identifier: appCalendar.localeIdentifier)
        formatter.dateStyle = .long
        formatter.timeStyle = .none
        return formatter
    }

    private func makeTimeFormatter(for appCalendar: AppCalendar) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.calendar = appCalendar.calendar
        formatter.locale = Locale(identifier: appCalendar.localeIdentifier)
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter
    }
}
