import Foundation

struct HistoryViewData {
    let title: String
    let rows: [HistoryRowViewData]

    static let empty = HistoryViewData(title: "History", rows: [])
}

struct HistoryRowViewData: Identifiable {
    let id: UUID
    let name: String
    let bank: TransactionBank
    let bankLabel: String
    let amountText: String
    let dateText: String
    let detailDateText: String
    let timeText: String
    let typeLabel: String
    let iconName: String
}
