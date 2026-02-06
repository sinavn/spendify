import Foundation

enum AppCurrency: String, CaseIterable, Identifiable {
    case irr
    case usd
    case eur
    case gbp

    static let storageKey = "app_currency"
    static let defaultCurrency: AppCurrency = .irr

    var id: String { rawValue }

    var code: String {
        switch self {
        case .irr:
            return "IRR"
        case .usd:
            return "USD"
        case .eur:
            return "EUR"
        case .gbp:
            return "GBP"
        }
    }

    var symbol: String {
        switch self {
        case .irr:
            return "ریال"
        case .usd:
            return "$"
        case .eur:
            return "€"
        case .gbp:
            return "£"
        }
    }

    var displayName: String {
        switch self {
        case .irr:
            return "Iranian Rial (ریال)"
        case .usd:
            return "US Dollar ($)"
        case .eur:
            return "Euro (€)"
        case .gbp:
            return "British Pound (£)"
        }
    }

    var localeIdentifier: String {
        switch self {
        case .irr:
            return "fa_IR"
        default:
            return "en_US_POSIX"
        }
    }

    var maximumFractionDigits: Int {
        switch self {
        case .irr:
            return 0
        default:
            return 2
        }
    }

    static var current: AppCurrency {
        let raw = UserDefaults.standard.string(forKey: storageKey) ?? defaultCurrency.rawValue
        return AppCurrency(rawValue: raw) ?? defaultCurrency
    }
}
