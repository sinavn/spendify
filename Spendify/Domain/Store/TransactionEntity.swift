import CoreData
import Foundation

@objc(TransactionEntity)
final class TransactionEntity: NSManagedObject {
    @NSManaged var id: UUID
    @NSManaged var name: String
    @NSManaged var amount: NSDecimalNumber
    @NSManaged var date: Date
    @NSManaged var typeRaw: String
    @NSManaged var bankRaw: String
    @NSManaged var balanceAfter: NSDecimalNumber?
    @NSManaged var rawSMS: String?
}

extension TransactionEntity {
    static let entityName = "TransactionEntity"

    static func makeModel(legacy: Bool = false) -> NSManagedObjectModel {
        func attribute(_ name: String, _ type: NSAttributeType, optional: Bool = false) -> NSAttributeDescription {
            let attribute = NSAttributeDescription()
            attribute.name = name
            attribute.attributeType = type
            attribute.isOptional = optional
            return attribute
        }

        let entity = NSEntityDescription()
        entity.name = entityName
        entity.managedObjectClassName = "TransactionEntity"
        entity.properties = [
            attribute("id", .UUIDAttributeType),
            attribute("name", .stringAttributeType),
            attribute("amount", legacy ? .doubleAttributeType : .decimalAttributeType),
            attribute("date", .dateAttributeType),
            attribute("typeRaw", .stringAttributeType),
            attribute("bankRaw", .stringAttributeType),
            attribute("balanceAfter", legacy ? .doubleAttributeType : .decimalAttributeType, optional: true),
            attribute("rawSMS", .stringAttributeType, optional: true)
        ]

        let model = NSManagedObjectModel()
        model.entities = [entity]
        return model
    }

    @discardableResult
    static func insert(_ transaction: BudgetTransaction, into context: NSManagedObjectContext) -> TransactionEntity {
        let entity = TransactionEntity(entity: entityDescription(in: context), insertInto: context)
        entity.apply(transaction)
        return entity
    }

    var domainModel: BudgetTransaction {
        BudgetTransaction(
            id: id,
            name: name,
            amount: amount.decimalValue,
            date: date,
            type: TransactionType(rawValue: typeRaw) ?? .expense,
            bank: TransactionBank(rawValue: bankRaw) ?? .unknown,
            balanceAfterTransaction: balanceAfter?.decimalValue,
            rawSMS: rawSMS
        )
    }

    func apply(_ transaction: BudgetTransaction) {
        id = transaction.id
        name = transaction.name
        amount = NSDecimalNumber(decimal: transaction.amount)
        date = transaction.date
        typeRaw = transaction.type.rawValue
        bankRaw = transaction.bank.rawValue
        balanceAfter = transaction.balanceAfterTransaction.map { NSDecimalNumber(decimal: $0) }
        rawSMS = transaction.rawSMS
    }
}

private extension TransactionEntity {
    static func entityDescription(in context: NSManagedObjectContext) -> NSEntityDescription {
        guard let entity = NSEntityDescription.entity(forEntityName: entityName, in: context) else {
            preconditionFailure("Missing Core Data entity '\(entityName)' — check the managed object model.")
        }
        return entity
    }
}
