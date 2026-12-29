import Combine
import CoreData
import Foundation

enum StoreError: LocalizedError {
    case duplicate, missing, migration

    var errorDescription: String? {
        switch self {
        case .duplicate: return "This bank SMS has already been imported."
        case .missing: return "This transaction no longer exists."
        case .migration: return "Could not migrate your transactions. The original data has been kept."
        }
    }
}

enum TransactionChange {
    case snapshot([BudgetTransaction])
    case saved(BudgetTransaction)
    case deleted(UUID)
}

// All reads and writes, including Shortcuts, share one ordered queue.
actor PersistenceController {
    static let shared = PersistenceController()
    nonisolated let changes = PassthroughSubject<TransactionChange, Never>()
    private let url: URL?
    private let migrateLegacy: Bool
    private let demoDate: Date?
    private var context: NSManagedObjectContext?

    init(url: URL? = NSPersistentContainer.defaultDirectoryURL().appendingPathComponent("Spendify.sqlite"),
         migrateLegacy: Bool = true) {
        self.url = url
        self.migrateLegacy = migrateLegacy
        demoDate = nil
    }

    init(demoAt date: Date) {
        url = nil
        migrateLegacy = false
        demoDate = date
    }

    private func database() throws -> NSManagedObjectContext {
        if let context { return context }
        let coordinator = NSPersistentStoreCoordinator(managedObjectModel: TransactionEntity.makeModel())
        if let url {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try LegacyDataMigrator.upgradeSQLite(at: url, coordinator: coordinator)
        }
        try coordinator.addPersistentStore(ofType: url == nil ? NSInMemoryStoreType : NSSQLiteStoreType,
                                           configurationName: nil, at: url)
        let context = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
        context.persistentStoreCoordinator = coordinator
        if let demoDate {
            try context.performAndWait {
                for row in DemoData.transactions(now: demoDate) {
                    TransactionEntity.insert(row, into: context)
                }
                try context.save()
                context.reset()
            }
        }
        if migrateLegacy {
            try context.performAndWait {
                try LegacyDataMigrator.migrateIfNeeded(in: context, defaults: .standard)
            }
        }
        self.context = context
        return context
    }

    func reload() throws {
        let context = try database()
        let rows = try context.performAndWait {
            let request = NSFetchRequest<TransactionEntity>(entityName: TransactionEntity.entityName)
            request.sortDescriptors = [NSSortDescriptor(key: "date", ascending: false)]
            request.returnsObjectsAsFaults = false
            defer { context.reset() }
            return try context.fetch(request).map(\.domainModel)
        }
        changes.send(.snapshot(rows))
    }

    func add(_ transaction: BudgetTransaction) throws {
        try write(.saved(transaction)) { context in
            if let sms = transaction.rawSMS {
                let request = NSFetchRequest<TransactionEntity>(entityName: TransactionEntity.entityName)
                request.predicate = NSPredicate(format: "rawSMS == %@", sms)
                request.fetchLimit = 1
                if try context.count(for: request) > 0 { throw StoreError.duplicate }
            }
            TransactionEntity.insert(transaction, into: context)
        }
    }

    func update(_ transaction: BudgetTransaction) throws {
        try write(.saved(transaction)) { context in
            try Self.entity(transaction.id, in: context).apply(transaction)
        }
    }

    func delete(id: UUID) throws {
        try write(.deleted(id)) { context in
            context.delete(try Self.entity(id, in: context))
        }
    }

    private func write(_ change: TransactionChange, block: (NSManagedObjectContext) throws -> Void) throws {
        let context = try database()
        try context.performAndWait {
            defer { context.reset() }
            try block(context)
            try context.save()
        }
        changes.send(change)
    }

    private static func entity(_ id: UUID, in context: NSManagedObjectContext) throws -> TransactionEntity {
        let request = NSFetchRequest<TransactionEntity>(entityName: TransactionEntity.entityName)
        request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
        request.fetchLimit = 1
        guard let entity = try context.fetch(request).first else { throw StoreError.missing }
        return entity
    }
}
