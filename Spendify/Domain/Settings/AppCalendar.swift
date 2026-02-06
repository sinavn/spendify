import Foundation

enum AppCalendar: String, CaseIterable, Identifiable {
    case gregorian
    case persian

    static let storageKey = "app_calendar"
    static let defaultCalendar: AppCalendar = .persian

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .gregorian:
            return "Gregorian"
        case .persian:
            return "Persian (Jalali)"
        }
    }

    var calendar: Calendar {
        switch self {
        case .gregorian:
            return Calendar(identifier: .gregorian)
        case .persian:
            return Calendar(identifier: .persian)
        }
    }

    var localeIdentifier: String {
        switch self {
        case .gregorian:
            return "en_US_POSIX"
        case .persian:
            return "fa_IR"
        }
    }

    var todayLabel: String {
        switch self {
        case .gregorian:
            return "Today"
        case .persian:
            return "امروز"
        }
    }

    var yesterdayLabel: String {
        switch self {
        case .gregorian:
            return "Yesterday"
        case .persian:
            return "دیروز"
        }
    }

    static var current: AppCalendar {
        let raw = UserDefaults.standard.string(forKey: storageKey) ?? defaultCalendar.rawValue
        return AppCalendar(rawValue: raw) ?? defaultCalendar
    }
}
