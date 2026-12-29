import Foundation

enum DemoData {
    static let storageKey = "showDemoData"

    static func transactions(now: Date) -> [BudgetTransaction] {
        let examples: [(String, TransactionType, Int, TransactionBank)] = [
            ("خرید روزانه", .expense, 2_850_000, .blu),
            ("انتقال به پس‌انداز", .transfer, 12_000_000, .saman),
            ("دستمزد پروژه", .income, 48_000_000, .mellat),
            ("کتاب‌فروشی", .expense, 3_900_000, .resalat),
            ("Coffee", .expense, 1_250_000, .saman),
            ("بازگشت وجه", .income, 2_450_000, .blu),
            ("Metro", .expense, 120_000, .manual),
            ("خرید اینترنتی", .expense, 6_800_000, .mellat),
            ("انتقال وجه", .transfer, 3_600_000, .resalat),
            ("حقوق", .income, 56_000_000, .saman),
            ("Groceries", .expense, 8_450_000, .blu),
            ("اشتراک ماهانه", .expense, 1_500_000, .resalat)
        ]
        var balances: [TransactionBank: Int] = [
            .saman: 212_600_000, .blu: 39_850_000, .mellat: 147_200_000, .resalat: 18_750_000
        ]
        // Work backwards from the newest balance so consecutive snapshots agree.
        return (0..<36).map { index in
            let (name, type, base, bank) = examples[index % examples.count]
            let amount = base + (index / examples.count) * 50_000
            let balance = balances[bank]
            if let balance {
                balances[bank] = balance + (type == .income ? -amount : amount)
            }
            let hours = index < 4 ? index : (index - 3) * 31
            return BudgetTransaction(name: name, amount: Decimal(amount),
                                     date: now.addingTimeInterval(-Double(hours * 3600 + 60)),
                                     type: type, bank: bank,
                                     balanceAfterTransaction: balance.map { Decimal($0) },
                                     rawSMS: balance.map { "\(bank.label) · DEMO\n\(name)\nمبلغ \(amount) ریال\nمانده \($0) ریال" })
        }
    }
}
