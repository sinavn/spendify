import Foundation

enum TransactionType: String, Codable, CaseIterable {
    case expense
    case income
    case transfer
}

enum TransactionBank: String, Codable, CaseIterable {
    case saman
    case blu
    case mellat
    case resalat
    case manual
    case unknown

    var label: String {
        switch self {
        case .saman:
            return "Saman"
        case .blu:
            return "Blu"
        case .mellat:
            return "Mellat"
        case .resalat:
            return "Resalat"
        case .manual:
            return "Manual"
        case .unknown:
            return "Unknown"
        }
    }

    static var filterableCases: [TransactionBank] {
        [.saman, .blu, .mellat, .resalat, .manual, .unknown]
    }

    static var manualSelectableCases: [TransactionBank] {
        [.manual, .saman, .blu, .mellat, .resalat]
    }

    static var supportedBalanceBanks: [TransactionBank] {
        [.saman, .blu, .mellat, .resalat]
    }
}

struct BudgetTransaction: Identifiable, Codable {
    let id: UUID
    let name: String
    let amount: Decimal
    let date: Date
    let type: TransactionType
    let bank: TransactionBank
    let balanceAfterTransaction: Decimal?
    let rawSMS: String?

    init(
        id: UUID = UUID(),
        name: String,
        amount: Decimal,
        date: Date,
        type: TransactionType,
        bank: TransactionBank = .manual,
        balanceAfterTransaction: Decimal? = nil,
        rawSMS: String? = nil
    ) {
        self.id = id
        self.name = name
        self.amount = amount
        self.date = date
        self.type = type
        self.bank = bank
        self.balanceAfterTransaction = balanceAfterTransaction
        self.rawSMS = rawSMS
    }

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case amount
        case date
        case type
        case bank
        case balanceAfterTransaction
        case rawSMS
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        amount = try container.decode(Decimal.self, forKey: .amount)
        date = try container.decode(Date.self, forKey: .date)
        type = try container.decode(TransactionType.self, forKey: .type)
        bank = try container.decodeIfPresent(TransactionBank.self, forKey: .bank) ?? .unknown
        balanceAfterTransaction = try container.decodeIfPresent(Decimal.self, forKey: .balanceAfterTransaction)
        rawSMS = try container.decodeIfPresent(String.self, forKey: .rawSMS)
    }
}

extension TransactionType {
    var label: String {
        switch self {
        case .expense:
            return "Expense"
        case .income:
            return "Income"
        case .transfer:
            return "Transfer"
        }
    }

    var iconName: String {
        switch self {
        case .expense:
            return "arrow.up.circle.fill"
        case .income:
            return "arrow.down.circle.fill"
        case .transfer:
            return "arrow.left.arrow.right.circle.fill"
        }
    }
}
