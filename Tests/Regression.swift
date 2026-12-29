import Foundation
import CoreData
import Combine

@main
struct Regression {
    static func main() async throws {
        try legacyMigration()
        try parserChecks()
        await rendering()
        try await activityDetails()
        try await liveStore()
        try await demoIsolation()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("Spendify.sqlite")
        let tx = BudgetTransaction(name: "Old", amount: Decimal(string: "19.99")!, date: Date(), type: .income, balanceAfterTransaction: 4567)
        try seed(url, tx)
        let db = PersistenceController(url: url, migrateLegacy: false)
        let token = db.changes.sink { change in
            if case let .snapshot(rows) = change {
                precondition(rows.contains { $0.id == tx.id && $0.amount == tx.amount && $0.balanceAfterTransaction == 4567 })
                if rows.count > 1 {
                    precondition(rows.contains { $0.amount == Decimal(string: "19.99") && $0.balanceAfterTransaction == Decimal(string: "9007199254740993") })
                }
            }
        }
        defer { token.cancel() }
        try await db.reload()
        let sms = BudgetTransaction(name: "New", amount: Decimal(string: "19.99")!, date: Date(), type: .expense,
                                    balanceAfterTransaction: Decimal(string: "9007199254740993"), rawSMS: "sample")
        try await db.add(sms)
        try await db.reload()
        do { try await db.add(sms); fatalError("duplicate") } catch StoreError.duplicate {}
        try await db.delete(id: sms.id)
        do { try await db.update(sms); fatalError("resurrected") } catch StoreError.missing {}
        print("SQLite migration and writes passed")
    }

    @MainActor
    static func demoIsolation() async throws {
        let now = Date()
        let regular = PersistenceController(url: nil, migrateLegacy: false)
        let original = BudgetTransaction(name: "Private", amount: 77, date: now, type: .expense)
        try await regular.add(original)
        let demo = PersistenceController(demoAt: now)
        let sample = TransactionStore(persistence: demo)
        for _ in 0..<100 where sample.transactions.isEmpty {
            try await Task.sleep(nanoseconds: 10_000_000)
        }
        let initial = sample.transactions
        precondition(initial.count == DemoData.transactions(now: now).count)
        precondition(Set(initial.map(\.bank)).isSuperset(of: TransactionBank.supportedBalanceBanks))
        precondition(!initial.contains { $0.id == original.id })
        do {
            try await demo.delete(id: original.id)
            fatalError("Demo accessed a real row")
        } catch StoreError.missing {}
        let added = BudgetTransaction(name: "Temporary", amount: 10, date: now, type: .income)
        try await demo.add(added)
        try await demo.update(BudgetTransaction(id: added.id, name: "Updated", amount: 20, date: now, type: .income))
        try await demo.delete(id: initial[0].id)
        try await demo.reload()
        try await waitForRows(sample, [added.id] + initial.dropFirst().map(\.id))
        precondition(sample.transactions.first?.amount == 20)
        let restored = TransactionStore(persistence: regular)
        try await waitForRows(restored, [original.id])
        precondition(restored.transactions.first?.amount == 77)
        print("Demo store isolation, edits, deletion and reload passed")
    }

    @MainActor
    static func liveStore() async throws {
        let db = PersistenceController(url: nil, migrateLegacy: false)
        let store = TransactionStore(persistence: db)
        let first = BudgetTransaction(name: "A", amount: 5, date: Date(), type: .expense, rawSMS: "same")
        let second = BudgetTransaction(name: "B", amount: 12, date: first.date.addingTimeInterval(-500), type: .income)
        try await db.add(first)
        try await db.add(second)
        let duplicate = BudgetTransaction(name: "A", amount: 5, date: Date(), type: .expense, rawSMS: "same")
        do { try await db.add(duplicate); fatalError("duplicate raw SMS") } catch StoreError.duplicate {}
        try await waitForRows(store, [first.id, second.id])
        let edited = BudgetTransaction(id: second.id, name: "Edited", amount: 15, date: first.date.addingTimeInterval(120), type: .income)
        try await db.update(edited)
        try await waitForRows(store, [second.id, first.id])
        try await db.delete(id: first.id)
        try await waitForRows(store, [second.id])
        print("Live store notifications, duplicate protection and ordering passed")
    }

    @MainActor
    static func waitForRows(_ store: TransactionStore, _ ids: [UUID]) async throws {
        for _ in 0..<100 {
            if store.transactions.map(\.id) == ids { return }
            try await Task.sleep(nanoseconds: 10_000_000)
        }
        fatalError("Missing store update")
    }

    static func legacyMigration() throws {
        let coordinator = NSPersistentStoreCoordinator(managedObjectModel: TransactionEntity.makeModel())
        try coordinator.addPersistentStore(ofType: NSInMemoryStoreType, configurationName: nil, at: nil)
        let context = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
        context.persistentStoreCoordinator = coordinator
        try context.performAndWait {
            let suite = "Spendify-test-\(UUID())"
            let defaults = UserDefaults(suiteName: suite)!
            defer { defaults.removePersistentDomain(forName: suite) }
            let key = "saved_transactions"
            let flag = "did_migrate_legacy_transactions_to_coredata_v1"
            let bad = Data("[{}]".utf8)
            defaults.set(bad, forKey: key)
            do {
                try LegacyDataMigrator.migrateIfNeeded(in: context, defaults: defaults)
                fatalError("invalid data accepted")
            } catch is DecodingError {}
            precondition(defaults.data(forKey: key) == bad && !defaults.bool(forKey: flag))
            let tx = BudgetTransaction(name: "Retry", amount: 120, date: Date(), type: .expense)
            let data = try JSONEncoder().encode([tx])
            defaults.set(data, forKey: key)
            // Force a validation failure during save, then retry with a healthy context.
            NSEntityDescription.insertNewObject(forEntityName: TransactionEntity.entityName, into: context).setValue(UUID(), forKey: "id")
            do {
                try LegacyDataMigrator.migrateIfNeeded(in: context, defaults: defaults)
                fatalError("invalid entity saved")
            } catch {
                context.reset()
            }
            precondition(defaults.data(forKey: key) == data && !defaults.bool(forKey: flag))
            for _ in 0..<2 {
                try LegacyDataMigrator.migrateIfNeeded(in: context, defaults: defaults)
                precondition(defaults.data(forKey: key) == nil && defaults.bool(forKey: flag))
                let rows = try context.fetch(NSFetchRequest<TransactionEntity>(entityName: TransactionEntity.entityName))
                precondition(rows.count == 1 && rows.first?.id == tx.id)
                defaults.set(data, forKey: key)
            }
        }
        print("Legacy recovery and retry passed")
    }

    static func parserChecks() throws {
        for input in ["12abc", "12,50", "1.2.3", "1 2", "1e10"] {
            precondition(TransactionInputParser.parseAmount(input) == nil)
        }
        precondition(TransactionInputParser.parseAmount("۱۲٫۵۰") == Decimal(string: "12.50"))
        precondition(TransactionInputParser.parseAmount("۱۲٬۰۰۰") == 12000)
        for sms in ["برداشت پول\nموجودی: 9,450,000 ریال",
                    "رمز پویا 123456\nبرداشت پول\n120,000 ریال",
                    "بانک سامان\nبرداشت مبلغ ۱۲۰٬۰۰۰ ناموفق",
                    "OTP\nحساب 123-4567890\nبرداشت 250,000\n04/11/22-21:05",
                    "کد تأیید\n+ 1,000,000\nمانده 15,340,000\n11/22_13:45"] {
            precondition(BankSMSParser.parse(sms) == nil)
        }
        let samples: [(String, TransactionBank, Decimal, Decimal?)] = [
            ("بانک سامان\nبرداشت مبلغ ۸۲۵٬۰۰۰ خریدکالا\nمانده 426,506,482\n1404/11/22\n21:47:48", .saman, 825000, 426506482),
            ("برداشت پول\n120,000 ریال از حساب شما پرید\nموجودی: 9,450,000 ریال\n1404.11.22 09:15", .blu, 120000, 9450000),
            ("حساب 123-4567890\nبرداشت 250,000\n04/11/22-21:05", .mellat, 250000, nil),
            ("+ 1,000,000\nمانده 15,340,000\n11/22_13:45", .resalat, 1000000, 15340000)
        ]
        for (sms, bank, amount, balance) in samples {
            let parsed = BankSMSParser.parse(sms)
            precondition(parsed?.bank == bank && parsed?.amount == amount && parsed?.balanceAfterTransaction == balance)
        }
        print("Input and four bank parsers passed")
    }

    static func activityDetails() async throws {
        let now = Date()
        let money = CurrencyFormatter()
        let rows = [
            BudgetTransaction(name: "Future", amount: 500, date: now.addingTimeInterval(60), type: .expense, bank: .blu, balanceAfterTransaction: 999),
            BudgetTransaction(name: "Purchase", amount: 30, date: now, type: .expense, bank: .blu),
            BudgetTransaction(name: "Cash", amount: 70, date: now, type: .expense, bank: .manual),
            BudgetTransaction(name: "Salary", amount: 10, date: now, type: .income, bank: .blu, balanceAfterTransaction: 0),
            BudgetTransaction(name: "Old", amount: 5, date: now.addingTimeInterval(-4000000), type: .expense, bank: .blu, balanceAfterTransaction: 100)
        ]
        let spent = try await ActivityViewData.render(rows, scope: .metric(.expense), period: .last30Days, now: now)
        precondition(spent.amount == money.string(from: 100) && spent.count == 2)
        precondition(spent.breakdown.map(\.id) == [.bank(.blu), .bank(.manual)])
        precondition(abs(spent.breakdown[0].share - 0.3) < 0.0001)
        precondition(spent.sections.flatMap(\.rows).map(\.id) == [rows[1].id, rows[2].id])
        let bank = try await ActivityViewData.render(rows, scope: .bank(.blu), period: .last30Days, now: now)
        precondition(bank.count == 3 && bank.amount == money.string(from: 0))
        precondition(bank.breakdown.map(\.total) == [10, 35].map { money.string(from: $0) })
        let empty = try await ActivityViewData.render(rows, scope: .metric(.transfer), period: .allTime, now: now)
        precondition(empty.count == 0 && empty.sections.isEmpty && empty.breakdown.isEmpty)
        precondition(empty.amount == money.string(from: 0))
        print("Activity totals, periods, balances and empty states passed")
    }

    static func rendering() async {
        let now = Date()
        for calendar in [Calendar(identifier: .gregorian), Calendar(identifier: .persian)] {
            let range = BudgetOverviewRenderer().totalsDateRange(period: .last30Days, now: now, calendar: calendar)
            precondition(range.lowerBound == calendar.date(byAdding: .day, value: -29, to: calendar.startOfDay(for: now)))
            precondition(range.upperBound == now)
        }
        let snapshots = [
            BudgetTransaction(name: "Now", amount: 12, date: now, type: .expense, bank: .blu, balanceAfterTransaction: 0),
            BudgetTransaction(name: "Old", amount: 30, date: now.addingTimeInterval(-4000000), type: .expense, bank: .blu, balanceAfterTransaction: 30),
            BudgetTransaction(name: "Older", amount: 45, date: now.addingTimeInterval(-4000000), type: .expense, bank: .saman, balanceAfterTransaction: 90)
        ]
        let summary = await BudgetOverviewRenderer.render(snapshots, period: .last30Days)
        precondition(summary.bankBalances.map(\.balance) == [90, 0])
        precondition(summary.spentText == CurrencyFormatter().string(from: 12))
        precondition(summary.balanceText == CurrencyFormatter().string(from: 90))
        let rows = (0..<10000).map { i in
            BudgetTransaction(name: "Test", amount: 100, date: now.addingTimeInterval(-Double(i)*3600),
                              type: .expense, bank: i % 2 == 0 ? .blu : .saman, balanceAfterTransaction: 1500)
        }
        let start = Date()
        let overview = await BudgetOverviewRenderer.render(rows, period: .last30Days)
        let middle = Date()
        let history = await HistoryRenderer.render(rows, bank: nil)
        let end = Date()
        precondition(overview.transactions.map(\.id) == rows.prefix(10).map(\.id))
        precondition(history.sections.flatMap(\.rows).map(\.id) == rows.map(\.id))
        let filtered = await HistoryRenderer.render(rows, bank: .blu)
        precondition(filtered.sections.flatMap(\.rows).map(\.id) == rows.filter { $0.bank == .blu }.map(\.id))
        precondition(filtered.availableBanks == [.saman, .blu])
        print("10k rows: overview \(middle.timeIntervalSince(start)*1000) ms, history \(end.timeIntervalSince(middle)*1000) ms")
    }

    static func seed(_ url: URL, _ tx: BudgetTransaction) throws {
        let model = TransactionEntity.makeModel(legacy: true)
        let coordinator = NSPersistentStoreCoordinator(managedObjectModel: model)
        let store = try coordinator.addPersistentStore(ofType: NSSQLiteStoreType, configurationName: nil, at: url)
        let context = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
        context.persistentStoreCoordinator = coordinator
        try context.performAndWait {
            let row = NSEntityDescription.insertNewObject(forEntityName: TransactionEntity.entityName, into: context)
            row.setValuesForKeys(["id": tx.id, "name": tx.name, "amount": 19.99, "date": tx.date,
                                  "typeRaw": "income", "bankRaw": "manual", "balanceAfter": 4567.0])
            try context.save()
        }
        try coordinator.remove(store)
    }
}
