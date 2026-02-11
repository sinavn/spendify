import Foundation

enum BankSMSParser {
    static func parse(_ sms: String) -> BudgetTransaction? {
        let normalizedText = normalize(sms)
        let lines = normalizedText
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        if let tx = parseSaman(text: normalizedText, lines: lines) {
            return withRawSMS(tx, sms: sms)
        }

        if let tx = parseBlu(text: normalizedText, lines: lines) {
            return withRawSMS(tx, sms: sms)
        }

        if let tx = parseMellat(text: normalizedText, lines: lines) {
            return withRawSMS(tx, sms: sms)
        }

        if let tx = parseResalat(text: normalizedText, lines: lines) {
            return withRawSMS(tx, sms: sms)
        }

        return nil
    }

    private static func withRawSMS(_ transaction: BudgetTransaction, sms: String) -> BudgetTransaction {
        let trimmedSMS = sms.trimmingCharacters(in: .whitespacesAndNewlines)
        return BudgetTransaction(
            id: transaction.id,
            name: transaction.name,
            amount: transaction.amount,
            date: transaction.date,
            type: transaction.type,
            bank: transaction.bank,
            balanceAfterTransaction: transaction.balanceAfterTransaction,
            rawSMS: trimmedSMS.isEmpty ? nil : trimmedSMS
        )
    }

    /*
     Expected Saman SMS (successful transaction):
     بانک سامان
     برداشت مبلغ 825,000 خريدکالا
     از 2137-800-4768292-1
     مانده 426,506,482
     1404/11/22
     21:47:48
     */
    private static func parseSaman(text: String, lines: [String]) -> BudgetTransaction? {
        guard text.contains("بانک سامان") else {
            return nil
        }

        guard !isOneTimePasswordMessage(text: text, lines: lines) else {
            return nil
        }

        guard let amountLine = lines.first(where: { $0.contains("مبلغ") }),
              let amount = parseAmount(in: amountLine),
              isSettledSamanTransaction(text: text, amountLine: amountLine) else {
            return nil
        }

        let type = transactionType(for: text, amountLine: amountLine)
        var title = titleAfterAmount(in: amountLine)
        if title.isEmpty {
            title = defaultTitle(for: type)
        }

        let date = parsePersianDateWithSlashes(in: text) ?? Date()
        let balanceAfterTransaction = parseBalance(in: lines)

        return BudgetTransaction(
            name: title,
            amount: amount,
            date: date,
            type: type,
            bank: .saman,
            balanceAfterTransaction: balanceAfterTransaction
        )
    }

    /*
     Expected Blu SMS:
     برداشت پول
     120,000 ریال از حساب شما پرید
     موجودی: 9,450,000 ریال
     1404.11.22 09:15
     */
    private static func parseBlu(text: String, lines: [String]) -> BudgetTransaction? {
        let looksLikeBlu =
            text.contains("بلو") ||
            text.contains("برداشت پول") ||
            text.contains("واریز پول") ||
            ((text.contains("نشست") || text.contains("پرید")) && text.contains("موجودی") && text.contains("ریال"))

        guard looksLikeBlu else {
            return nil
        }

        let type: TransactionType
        if text.contains("واریز پول") || text.contains("به حساب شما نشست") || text.contains("به حسابتان نشست") || text.contains("نشست") {
            type = .income
        } else if text.contains("برداشت پول") || text.contains("از حساب شما پرید") || text.contains("از حسابتان پرید") || text.contains("پرید") {
            type = .expense
        } else {
            return nil
        }

        guard let amount = parseFirstAmountBeforeBalance(in: text) else {
            return nil
        }

        let title = lines.first(where: { $0 == "برداشت پول" || $0 == "واریز پول" }) ?? defaultTitle(for: type)
        let date = parsePersianDateWithFlexibleSeparators(in: text) ?? Date()
        let balanceAfterTransaction = parseBalance(in: lines)

        return BudgetTransaction(
            name: title,
            amount: amount,
            date: date,
            type: type,
            bank: .blu,
            balanceAfterTransaction: balanceAfterTransaction
        )
    }

    /*
     Expected Mellat SMS:
     حساب 123-4567890
     برداشت 250,000
     04/11/22-21:05
     */
    private static func parseMellat(text: String, lines: [String]) -> BudgetTransaction? {
        guard lines.contains(where: { $0.contains("حساب") }),
              let actionLine = lines.first(where: { $0.contains("برداشت") || $0.contains("واریز") }),
              let amount = parseAmount(in: actionLine),
              let date = parseMellatDate(in: text) else {
            return nil
        }

        let type: TransactionType = actionLine.contains("واریز") ? .income : .expense
        let title = defaultTitle(for: type)
        let balanceAfterTransaction = parseBalance(in: lines)

        return BudgetTransaction(
            name: title,
            amount: amount,
            date: date,
            type: type,
            bank: .mellat,
            balanceAfterTransaction: balanceAfterTransaction
        )
    }

    /*
     Expected Resalat SMS:
     + 1,000,000
     مانده 15,340,000
     11/22_13:45
     */
    private static func parseResalat(text: String, lines: [String]) -> BudgetTransaction? {
        guard lines.contains(where: { $0.contains("مانده") }),
              let signedAmountLine = lines.first(where: { $0.range(of: #"^[+-]\s*[0-9,]+$"#, options: .regularExpression) != nil }),
              let signedAmount = parseSignedAmount(in: signedAmountLine),
              let date = parseResalatDate(in: text) else {
            return nil
        }

        let type: TransactionType = signedAmount.sign == "+" ? .income : .expense
        let title = defaultTitle(for: type)
        let balanceAfterTransaction = parseBalance(in: lines)

        return BudgetTransaction(
            name: title,
            amount: signedAmount.amount,
            date: date,
            type: type,
            bank: .resalat,
            balanceAfterTransaction: balanceAfterTransaction
        )
    }

    private static func transactionType(for text: String, amountLine: String) -> TransactionType {
        if amountLine.contains("انتقال وجه") || text.contains("انتقال وجه") {
            return .transfer
        }

        if text.contains("واریز") {
            return .income
        }

        return .expense
    }

    private static func isSettledSamanTransaction(text: String, amountLine: String) -> Bool {
        let transactionMarkers = ["برداشت", "واریز", "انتقال وجه", "انتقال"]
        return transactionMarkers.contains { marker in
            amountLine.contains(marker) || text.contains(marker)
        }
    }

    private static func isOneTimePasswordMessage(text: String, lines: [String]) -> Bool {
        let lowercasedText = text.lowercased()
        let otpMarkers = [
            "زمان اعتبار رمز",
            "اعتبار رمز",
            "رمز یکبار مصرف",
            "رمز یک بار مصرف",
            "رمز پویا",
            "کد تایید",
            "کد تأیید",
            "otp",
            "2fa"
        ]

        if otpMarkers.contains(where: { lowercasedText.contains($0) }) {
            return true
        }

        if lines.contains(where: { $0.hasPrefix("رمز ") || $0.hasPrefix("رمز:") }) {
            return !isSettledSamanTransaction(text: text, amountLine: "")
        }

        return false
    }

    private static func parseAmount(in text: String) -> Double? {
        guard let amountRange = text.range(of: #"[0-9,]+"#, options: .regularExpression) else {
            return nil
        }

        let token = String(text[amountRange]).replacingOccurrences(of: ",", with: "")
        return Double(token)
    }

    private static func parseFirstAmountBeforeBalance(in text: String) -> Double? {
        guard let regex = try? NSRegularExpression(pattern: #"([0-9,]+)\s*ریال"#, options: []) else {
            return nil
        }

        let nsRange = NSRange(text.startIndex..<text.endIndex, in: text)
        let matches = regex.matches(in: text, options: [], range: nsRange)
        guard let first = matches.first, first.numberOfRanges > 1,
              let amountRange = Range(first.range(at: 1), in: text) else {
            return nil
        }

        let token = String(text[amountRange]).replacingOccurrences(of: ",", with: "")
        return Double(token)
    }

    private static func parseSignedAmount(in text: String) -> (sign: String, amount: Double)? {
        guard let signRange = text.range(of: #"[+-]"#, options: .regularExpression),
              let amountRange = text.range(of: #"[0-9,]+"#, options: .regularExpression) else {
            return nil
        }

        let sign = String(text[signRange])
        let amountToken = String(text[amountRange]).replacingOccurrences(of: ",", with: "")
        guard let amount = Double(amountToken) else { return nil }

        return (sign, amount)
    }

    private static func parseBalance(in lines: [String]) -> Double? {
        let balanceMarkers = ["مانده", "موجودی", "باقیمانده", "balance"]
        for line in lines {
            if balanceMarkers.contains(where: { line.lowercased().contains($0) }),
               let balance = parseAmount(in: line) {
                return balance
            }
        }

        return nil
    }

    private static func titleAfterAmount(in line: String) -> String {
        guard let amountRange = line.range(of: #"[0-9,]+"#, options: .regularExpression) else {
            return ""
        }

        var title = String(line[amountRange.upperBound...]).trimmingCharacters(in: .whitespaces)
        title = title.replacingOccurrences(of: "ریال", with: "")
        title = title.replacingOccurrences(of: "ريال", with: "")
        title = title.trimmingCharacters(in: .whitespaces)
        return title
    }

    private static func parsePersianDateWithSlashes(in text: String) -> Date? {
        guard let dateParts = capture(#"(\d{4})/(\d{1,2})/(\d{1,2})"#, in: text) else {
            return nil
        }

        let year = Int(dateParts[0]) ?? 0
        let month = Int(dateParts[1]) ?? 0
        let day = Int(dateParts[2]) ?? 0
        guard year > 0, month > 0, day > 0 else {
            return nil
        }

        var hour = 0
        var minute = 0
        var second = 0

        if let timeParts = capture(#"(\d{1,2}):(\d{2})(?::(\d{2}))?"#, in: text) {
            hour = Int(timeParts[0]) ?? 0
            minute = Int(timeParts[1]) ?? 0
            if timeParts.count > 2 {
                second = Int(timeParts[2]) ?? 0
            }
        }

        return persianDate(year: year, month: month, day: day, hour: hour, minute: minute, second: second)
    }

    private static func parsePersianDateWithDots(in text: String) -> Date? {
        guard let dateParts = capture(#"(\d{4})\.(\d{1,2})\.(\d{1,2})"#, in: text) else {
            return nil
        }

        let year = Int(dateParts[0]) ?? 0
        let month = Int(dateParts[1]) ?? 0
        let day = Int(dateParts[2]) ?? 0
        guard year > 0, month > 0, day > 0 else {
            return nil
        }

        var hour = 0
        var minute = 0

        if let timeParts = capture(#"(\d{1,2}):(\d{2})(?::\d{2})?"#, in: text) {
            hour = Int(timeParts[0]) ?? 0
            minute = Int(timeParts[1]) ?? 0
        }

        return persianDate(year: year, month: month, day: day, hour: hour, minute: minute, second: 0)
    }

    private static func parsePersianDateWithFlexibleSeparators(in text: String) -> Date? {
        guard let dateParts = capture(#"(\d{4})[./٫](\d{1,2})[./٫](\d{1,2})"#, in: text) else {
            return nil
        }

        let year = Int(dateParts[0]) ?? 0
        let month = Int(dateParts[1]) ?? 0
        let day = Int(dateParts[2]) ?? 0
        guard year > 0, month > 0, day > 0 else {
            return nil
        }

        var hour = 0
        var minute = 0

        if let timeParts = capture(#"(\d{1,2})[:：](\d{2})(?::\d{2})?"#, in: text) {
            hour = Int(timeParts[0]) ?? 0
            minute = Int(timeParts[1]) ?? 0
        }

        return persianDate(year: year, month: month, day: day, hour: hour, minute: minute, second: 0)
    }

    private static func parseMellatDate(in text: String) -> Date? {
        guard let parts = capture(#"(\d{2})/(\d{1,2})/(\d{1,2})-(\d{1,2}):(\d{2})"#, in: text) else {
            return nil
        }

        let shortYear = Int(parts[0]) ?? 0
        let year = shortYear < 100 ? 1400 + shortYear : shortYear
        let month = Int(parts[1]) ?? 0
        let day = Int(parts[2]) ?? 0
        let hour = Int(parts[3]) ?? 0
        let minute = Int(parts[4]) ?? 0

        return persianDate(year: year, month: month, day: day, hour: hour, minute: minute, second: 0)
    }

    private static func parseResalatDate(in text: String) -> Date? {
        guard let parts = capture(#"(\d{1,2})/(\d{1,2})_(\d{1,2}):(\d{2})"#, in: text) else {
            return nil
        }

        let persianCalendar = Calendar(identifier: .persian)
        let currentYear = persianCalendar.component(.year, from: Date())
        let month = Int(parts[0]) ?? 0
        let day = Int(parts[1]) ?? 0
        let hour = Int(parts[2]) ?? 0
        let minute = Int(parts[3]) ?? 0

        return persianDate(year: currentYear, month: month, day: day, hour: hour, minute: minute, second: 0)
    }

    private static func persianDate(
        year: Int,
        month: Int,
        day: Int,
        hour: Int,
        minute: Int,
        second: Int
    ) -> Date? {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        components.hour = hour
        components.minute = minute
        components.second = second

        let persianCalendar = Calendar(identifier: .persian)
        return persianCalendar.date(from: components)
    }

    private static func capture(_ pattern: String, in text: String) -> [String]? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else {
            return nil
        }

        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        guard let match = regex.firstMatch(in: text, options: [], range: range) else {
            return nil
        }

        var values: [String] = []
        for index in 1..<match.numberOfRanges {
            let nsRange = match.range(at: index)
            guard nsRange.location != NSNotFound,
                  let stringRange = Range(nsRange, in: text) else {
                values.append("")
                continue
            }
            values.append(String(text[stringRange]))
        }
        return values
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
            "\u{066C}": ",", "\u{060C}": ",", "\u{066B}": ".", "\u{06D4}": ".", "\u{2024}": ".",
            "\u{FF0E}": ".", "\u{FF1A}": ":"
        ]

        normalized = String(String.UnicodeScalarView(normalized.unicodeScalars.map { scalarMap[$0] ?? $0 }))
        normalized = normalized.replacingOccurrences(of: "ي", with: "ی")
        normalized = normalized.replacingOccurrences(of: "ك", with: "ک")
        normalized = normalized.replacingOccurrences(of: "واريز", with: "واریز")
        normalized = normalized.replacingOccurrences(of: "بانك", with: "بانک")
        normalized = normalized.replacingOccurrences(of: "\u{200C}", with: "")
        normalized = normalized.replacingOccurrences(of: "\u{200D}", with: "")
        normalized = normalized.replacingOccurrences(of: "\u{200E}", with: "")
        normalized = normalized.replacingOccurrences(of: "\u{200F}", with: "")
        normalized = normalized.replacingOccurrences(of: "\u{202A}", with: "")
        normalized = normalized.replacingOccurrences(of: "\u{202B}", with: "")
        normalized = normalized.replacingOccurrences(of: "\u{202C}", with: "")

        return normalized
    }
}

enum SamanBankSMSParser {
    static func parse(_ sms: String) -> BudgetTransaction? {
        BankSMSParser.parse(sms)
    }
}
