import Foundation

final class CurrencyFormatter {
    private let currency: AppCurrency
    private let formatter: NumberFormatter

    init(currency: AppCurrency = .current) {
        self.currency = currency
        formatter = Self.makeFormatter(for: currency)
    }

    func string(from amount: Decimal) -> String {
        formatter.string(from: NSDecimalNumber(decimal: amount)) ?? "\(currency.symbol) \(amount)"
    }

    func signedAmountText(for transaction: BudgetTransaction) -> String {
        let amount = string(from: transaction.amount)
        switch transaction.type {
        case .expense:
            return "-\(amount)"
        case .income:
            return "+\(amount)"
        case .transfer:
            return amount
        }
    }

    private static func makeFormatter(for currency: AppCurrency) -> NumberFormatter {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currency.code
        formatter.currencySymbol = currency.symbol
        formatter.locale = Locale(identifier: currency.localeIdentifier)
        formatter.maximumFractionDigits = currency.maximumFractionDigits
        formatter.minimumFractionDigits = 0
        return formatter
    }
}
