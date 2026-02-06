import Foundation

final class TransactionStore {
    private(set) var transactions: [BudgetTransaction]

    init() {
        transactions = TransactionPersistence.load()
    }

    func reload() {
        transactions = TransactionPersistence.load()
    }

    func add(_ transaction: BudgetTransaction) {
        transactions.insert(transaction, at: 0)
        TransactionPersistence.save(transactions)
    }
}
