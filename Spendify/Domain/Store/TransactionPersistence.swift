import Foundation

enum TransactionPersistence {
    private static let key = "saved_transactions"

    static func load() -> [BudgetTransaction] {
        guard let data = UserDefaults.standard.data(forKey: key) else {
            return []
        }

        return (try? JSONDecoder().decode([BudgetTransaction].self, from: data)) ?? []
    }

    static func save(_ transactions: [BudgetTransaction]) {
        guard let data = try? JSONEncoder().encode(transactions) else {
            return
        }

        UserDefaults.standard.set(data, forKey: key)
    }

    static func append(_ transaction: BudgetTransaction) {
        var transactions = load()
        transactions.insert(transaction, at: 0)
        save(transactions)
    }
}
