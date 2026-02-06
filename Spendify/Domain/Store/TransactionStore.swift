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

    func update(_ transaction: BudgetTransaction) {
        guard let index = transactions.firstIndex(where: { $0.id == transaction.id }) else {
            return
        }

        transactions[index] = transaction
        TransactionPersistence.save(transactions)
    }

    func delete(id: UUID) {
        transactions.removeAll { $0.id == id }
        TransactionPersistence.save(transactions)
    }

    func transaction(id: UUID) -> BudgetTransaction? {
        transactions.first { $0.id == id }
    }
}
