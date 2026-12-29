import Foundation

final class AppFormatters {
    private struct CalendarCache {
        let appCalendar: AppCalendar
        let listDate: DateFormatter
        let detailDate: DateFormatter
        let time: DateFormatter
        let shortDate: DateFormatter
        let dateTime: DateFormatter

        init(appCalendar: AppCalendar) {
            self.appCalendar = appCalendar
            listDate = Self.makeFormatter(for: appCalendar, dateStyle: .medium, timeStyle: .none)
            detailDate = Self.makeFormatter(for: appCalendar, dateStyle: .long, timeStyle: .none)
            time = Self.makeFormatter(for: appCalendar, dateStyle: .none, timeStyle: .short)
            shortDate = Self.makeFormatter(for: appCalendar, dateStyle: .short, timeStyle: .none)
            dateTime = Self.makeFormatter(for: appCalendar, dateStyle: .short, timeStyle: .short)
        }

        private static func makeFormatter(
            for appCalendar: AppCalendar,
            dateStyle: DateFormatter.Style,
            timeStyle: DateFormatter.Style
        ) -> DateFormatter {
            let formatter = DateFormatter()
            formatter.calendar = appCalendar.calendar
            formatter.locale = Locale(identifier: appCalendar.localeIdentifier)
            formatter.dateStyle = dateStyle
            formatter.timeStyle = timeStyle
            return formatter
        }
    }

    private var cache = CalendarCache(appCalendar: AppCalendar.current)

    func updateIfNeeded(for appCalendar: AppCalendar) {
        if cache.appCalendar != appCalendar {
            cache = CalendarCache(appCalendar: appCalendar)
        }
    }

    func listDateText(_ date: Date, appCalendar: AppCalendar) -> String {
        updateIfNeeded(for: appCalendar)
        return cache.listDate.string(from: date)
    }

    func detailDateText(_ date: Date, appCalendar: AppCalendar) -> String {
        updateIfNeeded(for: appCalendar)
        return cache.detailDate.string(from: date)
    }

    func timeText(_ date: Date, appCalendar: AppCalendar) -> String {
        updateIfNeeded(for: appCalendar)
        return cache.time.string(from: date)
    }

    func shortDateText(_ date: Date, appCalendar: AppCalendar) -> String {
        updateIfNeeded(for: appCalendar)
        return cache.shortDate.string(from: date)
    }

    func dateTimeText(_ date: Date, appCalendar: AppCalendar) -> String {
        updateIfNeeded(for: appCalendar)
        return cache.dateTime.string(from: date)
    }

    func relativeDayText(
        _ date: Date,
        now: Date,
        appCalendar: AppCalendar,
        fallback: (Date) -> String
    ) -> String {
        let calendar = appCalendar.calendar

        if calendar.isDate(date, inSameDayAs: now) {
            return appCalendar.todayLabel
        }

        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now),
           calendar.isDate(date, inSameDayAs: yesterday) {
            return appCalendar.yesterdayLabel
        }

        return fallback(date)
    }
}
