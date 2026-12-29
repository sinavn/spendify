import CoreData
import Foundation

enum LegacyDataMigrator {
    static func migrateIfNeeded(in context: NSManagedObjectContext, defaults: UserDefaults) throws {
        let key = "saved_transactions"
        guard let data = defaults.data(forKey: key) else { return }
        let transactions = try JSONDecoder().decode([BudgetTransaction].self, from: data)
        let request = NSFetchRequest<TransactionEntity>(entityName: TransactionEntity.entityName)
        var ids = Set(try context.fetch(request).map(\.id))
        for transaction in transactions where ids.insert(transaction.id).inserted {
            TransactionEntity.insert(transaction, into: context)
        }
        try context.save()
        context.reset()
        let saved = Set(try context.fetch(request).map(\.id))
        guard ids.isSubset(of: saved), defaults.data(forKey: key) == data else {
            throw StoreError.migration
        }
        defaults.set(true, forKey: "did_migrate_legacy_transactions_to_coredata_v1")
        defaults.removeObject(forKey: key)
    }

    // The original programmatic model isn't available in a compiled model bundle.
    static func upgradeSQLite(at url: URL, coordinator: NSPersistentStoreCoordinator) throws {
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        let metadata = try NSPersistentStoreCoordinator.metadataForPersistentStore(
            ofType: NSSQLiteStoreType, at: url
        )
        let destination = coordinator.managedObjectModel
        guard !destination.isConfiguration(withName: nil, compatibleWithStoreMetadata: metadata) else { return }
        let source = TransactionEntity.makeModel(legacy: true)
        guard source.isConfiguration(withName: nil, compatibleWithStoreMetadata: metadata) else {
            throw StoreError.migration
        }
        let folder = url.deletingLastPathComponent().appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let temporary = folder.appendingPathComponent("Spendify.sqlite")
        let mapping = try NSMappingModel.inferredMappingModel(forSourceModel: source, destinationModel: destination)
        let manager = NSMigrationManager(sourceModel: source, destinationModel: destination)
        try manager.migrateStore(from: url, sourceType: NSSQLiteStoreType, options: nil,
                                 with: mapping, toDestinationURL: temporary,
                                 destinationType: NSSQLiteStoreType, destinationOptions: nil)
        try coordinator.replacePersistentStore(at: url, destinationOptions: nil,
                                               withPersistentStoreFrom: temporary,
                                               sourceOptions: nil, ofType: NSSQLiteStoreType)
    }
}
