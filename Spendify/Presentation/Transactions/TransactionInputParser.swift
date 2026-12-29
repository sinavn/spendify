import Foundation

enum TransactionInputParser {
    static func parseAmount(_ raw: String) -> Decimal? {
        let text = normalizeDigits(raw).trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "٫", with: ".")
        guard text.range(of: #"^(?:[0-9]+|[0-9]{1,3}(?:,[0-9]{3})+|[0-9]{1,3}(?: [0-9]{3})+)(?:\.[0-9]+)?$"#,
                         options: .regularExpression) != nil else { return nil }
        let cleaned = text.replacingOccurrences(of: ",", with: "").replacingOccurrences(of: " ", with: "")
        guard cleaned.filter(\.isNumber).count <= 38 else { return nil }
        return Decimal(string: cleaned, locale: Locale(identifier: "en_US_POSIX"))
    }

    static func normalizeDigits(_ text: String) -> String {
        let scalarMap: [UnicodeScalar: UnicodeScalar] = [
            "\u{06F0}": "0", "\u{06F1}": "1", "\u{06F2}": "2", "\u{06F3}": "3", "\u{06F4}": "4",
            "\u{06F5}": "5", "\u{06F6}": "6", "\u{06F7}": "7", "\u{06F8}": "8", "\u{06F9}": "9",
            "\u{0660}": "0", "\u{0661}": "1", "\u{0662}": "2", "\u{0663}": "3", "\u{0664}": "4",
            "\u{0665}": "5", "\u{0666}": "6", "\u{0667}": "7", "\u{0668}": "8", "\u{0669}": "9",
            "\u{066C}": ",", "\u{060C}": ","
        ]

        return String(String.UnicodeScalarView(text.unicodeScalars.map { scalarMap[$0] ?? $0 }))
    }
}
