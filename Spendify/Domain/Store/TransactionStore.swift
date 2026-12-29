import Combine
import Foundation

@MainActor
final class TransactionStore: ObservableObject {
    @Published private(set) var transactions: [BudgetTransaction] = []
    @Published var errorMessage: String?
    let persistence: PersistenceController
    private var subscription: AnyCancellable?

    init(persistence: PersistenceController = .shared) {
        self.persistence = persistence
        subscription = persistence.changes.receive(on: DispatchQueue.main).sink { [weak self] change in
            self?.apply(change)
        }
        reload()
    }

    private func apply(_ change: TransactionChange) {
        switch change {
        case .snapshot(let rows):
            transactions = rows
        case .saved(let transaction):
            var rows = transactions
            rows.removeAll { $0.id == transaction.id }
            let index = rows.firstIndex { $0.date <= transaction.date } ?? rows.endIndex
            rows.insert(transaction, at: index)
            transactions = rows
        case .deleted(let id):
            transactions.removeAll { $0.id == id }
        }
    }

    func reload() {
        Task {
            do { try await persistence.reload() }
            catch { errorMessage = error.localizedDescription }
        }
    }

    func delete(id: UUID, onSuccess: @escaping () -> Void = {}) {
        Task {
            do {
                try await persistence.delete(id: id)
                onSuccess()
            } catch { errorMessage = error.localizedDescription }
        }
    }

    func transaction(id: UUID) -> BudgetTransaction? {
        transactions.first { $0.id == id }
    }
}
