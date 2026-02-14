import Foundation

struct HistoryViewData {
    let title: String
    let rows: [HistoryRowViewData]
    let sections: [HistoryDaySectionViewData]

    static let empty = HistoryViewData(title: "History", rows: [], sections: [])
}

struct HistoryDaySectionViewData: Identifiable, Equatable {
    let title: String
    var rows: [HistoryRowViewData]
    var id: String { title }
}

struct HistoryRowViewData: Identifiable, Equatable {
    let id: UUID
    let name: String
    let bank: TransactionBank
    let bankLabel: String
    let type: TransactionType
    let balanceAfterText: String?
    let rawSMS: String?
    let amountText: String
    let dateText: String
    let detailDateText: String
    let timeText: String
    let typeLabel: String
    let iconName: String
}
