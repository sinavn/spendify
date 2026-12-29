import AppIntents
import Foundation

struct ParseSamanBankSMSIntent: AppIntent {
    static var title: LocalizedStringResource = "Parse Bank SMS"
    static var description = IntentDescription("Converts supported Persian bank SMS messages into a transaction.")
    static var openAppWhenRun = false

    @Parameter(title: "SMS Text")
    var smsText: String

    static var parameterSummary: some ParameterSummary {
        Summary("Parse \(\.$smsText)")
    }

    func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog {
        guard let transaction = BankSMSParser.parse(smsText) else {
            let message = "Could not parse the bank SMS text. Supported banks: Saman, Blu, Mellat, Resalat."
            return .result(value: message, dialog: IntentDialog(stringLiteral: message))
        }

        try await PersistenceController.shared.add(transaction)

        let output = UserDefaults.standard.bool(forKey: DemoData.storageKey)
            ? "Transaction saved. Details are hidden in demo mode."
            : outputText(for: transaction)
        return .result(value: output, dialog: IntentDialog(stringLiteral: output))
    }

    private func outputText(for transaction: BudgetTransaction) -> String {
        let formatter = CurrencyFormatter()
        let currencyAmount = formatter.string(from: transaction.amount)
        let balanceText = transaction.balanceAfterTransaction.map { formatter.string(from: $0) } ?? "n/a"
        let appCalendar = AppCalendar.current
        let dateFormatter = DateFormatter()
        dateFormatter.calendar = appCalendar.calendar
        dateFormatter.locale = Locale(identifier: appCalendar.localeIdentifier)
        dateFormatter.dateStyle = .medium
        dateFormatter.timeStyle = .short
        let date = dateFormatter.string(from: transaction.date)

        return "type=\(transaction.type.rawValue), bank=\(transaction.bank.rawValue), title=\(transaction.name), amount=\(currencyAmount), balanceAfter=\(balanceText), date=\(date)"
    }
}

struct SpendifyShortcuts: AppShortcutsProvider {
    static var shortcutTileColor: ShortcutTileColor = .teal

    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: ParseSamanBankSMSIntent(),
            phrases: [
                "Parse bank SMS in \(.applicationName)",
                "Convert bank SMS in \(.applicationName)",
                "افزودن پیامک بانک در \(.applicationName)"
            ],
            shortTitle: "Parse Bank SMS",
            systemImageName: "message.badge"
        )
    }
}
