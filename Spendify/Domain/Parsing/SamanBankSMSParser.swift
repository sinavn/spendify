import Foundation

enum SamanBankSMSParser {
    static func parse(_ sms: String) -> BudgetTransaction? {
        let normalizedText = normalize(sms)
        guard normalizedText.contains("بانک سامان") else {
            return nil
        }

        let lines = normalizedText
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        guard let amountLine = lines.first(where: { $0.contains("مبلغ") }),
              let parsedAmount = parseAmountAndTitle(from: amountLine) else {
            return nil
        }

        let type = parseType(from: normalizedText)
        let title = parsedAmount.title.isEmpty ? defaultTitle(for: type) : parsedAmount.title
        let date = parseDate(from: normalizedText) ?? Date()

        return BudgetTransaction(
            name: title,
            amount: parsedAmount.amount,
            date: date,
            type: type
        )
    }

    private static func parseType(from text: String) -> TransactionType {
        if text.contains("واریز") {
            return .income
        }

        if text.contains("انتقال وجه") {
            return .transfer
        }

        return .expense
    }

    private static func parseAmountAndTitle(from line: String) -> (amount: Double, title: String)? {
        guard let amountKeywordRange = line.range(of: "مبلغ") else {
            return nil
        }

        let tail = String(line[amountKeywordRange.upperBound...]).trimmingCharacters(in: .whitespaces)
        guard let amountRange = tail.range(of: #"[0-9,]+"#, options: .regularExpression) else {
            return nil
        }

        let token = String(tail[amountRange])
        let amountValue = token.replacingOccurrences(of: ",", with: "")
        guard let amount = Double(amountValue) else {
            return nil
        }

        var title = String(tail[amountRange.upperBound...]).trimmingCharacters(in: .whitespaces)
        title = title.replacingOccurrences(of: "ریال", with: "")
        title = title.replacingOccurrences(of: "ريال", with: "")
        title = title.trimmingCharacters(in: .whitespaces)

        return (amount, title)
    }

    private static func parseDate(from text: String) -> Date? {
        guard let dateRange = text.range(of: #"\b\d{4}/\d{1,2}/\d{1,2}\b"#, options: .regularExpression) else {
            return nil
        }

        let dateString = String(text[dateRange])
        let dateParts = dateString.split(separator: "/").compactMap { Int($0) }
        guard dateParts.count == 3 else {
            return nil
        }

        var hour = 0
        var minute = 0
        var second = 0

        if let timeRange = text.range(of: #"\b\d{1,2}:\d{2}(:\d{2})?\b"#, options: .regularExpression) {
            let timeString = String(text[timeRange])
            let timeParts = timeString.split(separator: ":").compactMap { Int($0) }
            if timeParts.count >= 2 {
                hour = timeParts[0]
                minute = timeParts[1]
            }
            if timeParts.count == 3 {
                second = timeParts[2]
            }
        }

        var components = DateComponents()
        components.year = dateParts[0]
        components.month = dateParts[1]
        components.day = dateParts[2]
        components.hour = hour
        components.minute = minute
        components.second = second

        let persianCalendar = Calendar(identifier: .persian)
        return persianCalendar.date(from: components)
    }

    private static func defaultTitle(for type: TransactionType) -> String {
        switch type {
        case .expense:
            return "برداشت"
        case .income:
            return "واریز"
        case .transfer:
            return "انتقال وجه"
        }
    }

    private static func normalize(_ text: String) -> String {
        var normalized = text

        let scalarMap: [UnicodeScalar: UnicodeScalar] = [
            "\u{06F0}": "0", "\u{06F1}": "1", "\u{06F2}": "2", "\u{06F3}": "3", "\u{06F4}": "4",
            "\u{06F5}": "5", "\u{06F6}": "6", "\u{06F7}": "7", "\u{06F8}": "8", "\u{06F9}": "9",
            "\u{0660}": "0", "\u{0661}": "1", "\u{0662}": "2", "\u{0663}": "3", "\u{0664}": "4",
            "\u{0665}": "5", "\u{0666}": "6", "\u{0667}": "7", "\u{0668}": "8", "\u{0669}": "9",
            "\u{066C}": ",", "\u{060C}": ","
        ]

        normalized = String(String.UnicodeScalarView(normalized.unicodeScalars.map { scalarMap[$0] ?? $0 }))
        normalized = normalized.replacingOccurrences(of: "ي", with: "ی")
        normalized = normalized.replacingOccurrences(of: "ك", with: "ک")
        normalized = normalized.replacingOccurrences(of: "واريز", with: "واریز")
        normalized = normalized.replacingOccurrences(of: "بانك", with: "بانک")

        return normalized
    }
}
