import Foundation

struct CurrencyFormatter {
    func string(from amount: Double) -> String {
        let currency = AppCurrency.current
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currency.code
        formatter.currencySymbol = currency.symbol
        formatter.locale = Locale(identifier: currency.localeIdentifier)
        formatter.maximumFractionDigits = currency.maximumFractionDigits
        formatter.minimumFractionDigits = 0

        return formatter.string(from: NSNumber(value: amount)) ?? "\(currency.symbol) \(Int(amount))"
    }
}
