import Foundation

enum ActivityScope: Hashable {
    case bank(TransactionBank)
    case metric(TransactionType)

    var title: String {
        switch self {
        case .bank(let bank): bank.label
        case .metric(.income): "Income"
        case .metric(.expense): "Spent"
        case .metric(.transfer): "Transfers"
        }
    }
}

struct ActivityViewData {
    struct Breakdown: Identifiable {
        let id: ActivityScope
        let total: String
        let count: Int
        let share: Double
    }

    let amount: String?
    let updatedAt: String?
    let count: Int
    let breakdown: [Breakdown]
    let sections: [HistoryDaySectionViewData]

    // The store supplies newest-first rows. Bank cards show the latest reported
    // balance independently of the date filter on the three flow cards.
    static func render(_ rows: [BudgetTransaction], scope: ActivityScope,
                       period: OverviewTotalsPeriod, now: Date = Date()) async throws -> Self {
        let calendar = AppCalendar.current
        let range: ClosedRange<Date>
        switch scope {
        case .bank: range = Date.distantPast...now
        case .metric:
            range = BudgetOverviewRenderer().totalsDateRange(period: period, now: now, calendar: calendar.calendar)
        }
        let formatter = CurrencyFormatter()
        var filtered: [BudgetTransaction] = []
        var groups: [ActivityScope: (amount: Decimal, count: Int)] = [:]
        var balance: BudgetTransaction?
        var total: Decimal = 0
        for row in rows {
            try Task.checkCancellation()
            if row.date < range.lowerBound { break }
            guard row.date <= now else { continue }
            let key: ActivityScope
            switch scope {
            case .bank(let bank):
                guard row.bank == bank else { continue }
                if balance == nil, row.balanceAfterTransaction != nil { balance = row }
                key = .metric(row.type)
            case .metric(let type):
                guard row.type == type else { continue }
                key = .bank(row.bank)
            }
            filtered.append(row)
            total += row.amount
            groups[key, default: (0, 0)].amount += row.amount
            groups[key, default: (0, 0)].count += 1
        }
        let amount: Decimal?
        let keys: [ActivityScope]
        switch scope {
        case .bank:
            amount = balance?.balanceAfterTransaction
            keys = [.metric(.income), .metric(.expense), .metric(.transfer)]
        case .metric:
            amount = total
            keys = TransactionBank.filterableCases.map(ActivityScope.bank)
        }
        let breakdown = keys.compactMap { key -> Breakdown? in
            guard let group = groups[key] else { return nil }
            let share = total > 0 ? NSDecimalNumber(decimal: group.amount / total).doubleValue : 0
            return Breakdown(id: key, total: formatter.string(from: group.amount), count: group.count, share: share)
        }
        let history = await HistoryRenderer.render(filtered, bank: nil)
        try Task.checkCancellation()
        return Self(amount: amount.map(formatter.string(from:)),
                    updatedAt: balance.map { AppFormatters().dateTimeText($0.date, appCalendar: calendar) },
                    count: filtered.count, breakdown: breakdown, sections: history.sections)
    }
}
