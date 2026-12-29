import Combine
import Foundation
import SwiftUI

@MainActor
final class HistoryViewModel: ObservableObject {
    @Published private(set) var viewData: HistoryViewData = .empty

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

    @Published private(set) var selectedBankFilter: TransactionBank?

    func selectBank(_ bank: TransactionBank?) {
        guard bank != selectedBankFilter else { return }
        selectedBankFilter = bank
        load()
    }

    private func render(_ rows: [BudgetTransaction]) {
        rendering?.cancel()
        let bank = selectedBankFilter
        rendering = Task { [weak self] in
            guard !Task.isCancelled else { return }
            let data = await HistoryRenderer.render(rows, bank: bank)
            guard !Task.isCancelled else { return }
            self?.viewData = data
        }
    }
}

struct HistoryRenderer {
    private let currencyFormatter = CurrencyFormatter()
    private let formatters = AppFormatters()

    static func render(_ rows: [BudgetTransaction], bank: TransactionBank?) async -> HistoryViewData {
        Self().map(transactions: rows, appCalendar: .current, bank: bank)
    }

    private func map(transactions: [BudgetTransaction], appCalendar: AppCalendar, bank: TransactionBank?) -> HistoryViewData {
        let now = Date()

        let calendar = appCalendar.calendar
        let today = calendar.startOfDay(for: now)
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)
        var banks: Set<TransactionBank> = []
        var sections: [HistoryDaySectionViewData] = []
        var dayStart = Date.distantFuture
        var title = ""
        var detailDate = ""

        // The store delivers newest first, so only the first row of each day needs date formatting.
        for transaction in transactions {
            if Task.isCancelled { return .empty }
            banks.insert(transaction.bank)
            guard bank == nil || bank == transaction.bank else { continue }
            if sections.isEmpty || transaction.date < dayStart {
                dayStart = calendar.startOfDay(for: transaction.date)
                if dayStart == today {
                    title = appCalendar.todayLabel
                } else if dayStart == yesterday {
                    title = appCalendar.yesterdayLabel
                } else {
                    title = formatters.listDateText(transaction.date, appCalendar: appCalendar)
                }
                detailDate = formatters.detailDateText(transaction.date, appCalendar: appCalendar)
                sections.append(HistoryDaySectionViewData(title: title, rows: []))
            }
            sections[sections.count - 1].rows.append(HistoryRowViewData(
                id: transaction.id,
                name: transaction.name,
                bank: transaction.bank,
                bankLabel: transaction.bank.label,
                type: transaction.type,
                balanceAfterText: transaction.balanceAfterTransaction.map { currencyFormatter.string(from: $0) },
                rawSMS: transaction.rawSMS,
                amountText: currencyFormatter.signedAmountText(for: transaction),
                dateText: title,
                detailDateText: detailDate,
                timeText: formatters.timeText(transaction.date, appCalendar: appCalendar),
                typeLabel: transaction.type.label,
                iconName: transaction.type.iconName
            ))
        }

        return HistoryViewData(title: "History", availableBanks: TransactionBank.filterableCases.filter(banks.contains),
                               sections: sections)
    }
}
