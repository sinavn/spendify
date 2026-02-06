import SwiftUI

struct RootView: View {
    private let transactionStore: TransactionStore
    @StateObject private var overviewViewModel: BudgetOverviewViewModel
    @StateObject private var historyViewModel: HistoryViewModel
    @State private var selectedTab: AppTab = .overview
    @State private var showAddSheet = false
    @AppStorage(AppCurrency.storageKey) private var currencyRawValue = AppCurrency.defaultCurrency.rawValue
    @AppStorage(AppCalendar.storageKey) private var calendarRawValue = AppCalendar.defaultCalendar.rawValue

    init() {
        let store = TransactionStore()
        transactionStore = store
        _overviewViewModel = StateObject(wrappedValue: BudgetOverviewViewModel(store: store))
        _historyViewModel = StateObject(wrappedValue: HistoryViewModel(store: store))
    }

    var body: some View {
        let selectedCalendar = AppCalendar(rawValue: calendarRawValue) ?? .defaultCalendar

        TabView(selection: $selectedTab) {
            NavigationStack {
                BudgetOverviewView(
                    viewModel: overviewViewModel,
                    store: transactionStore,
                    onAddTap: { showAddSheet = true },
                    onTransactionsChanged: refreshViewData
                )
            }
            .tag(AppTab.overview)
            .tabItem { Label("Overview", systemImage: "chart.bar") }

            NavigationStack {
                HistoryView(
                    viewModel: historyViewModel,
                    store: transactionStore,
                    onAddTap: { showAddSheet = true },
                    onTransactionsChanged: refreshViewData
                )
            }
            .tag(AppTab.history)
            .tabItem { Label("Transactions", systemImage: "list.bullet") }

            NavigationStack {
                SettingsView()
            }
            .tag(AppTab.settings)
            .tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .sheet(isPresented: $showAddSheet, onDismiss: refreshViewData) {
            AddTransactionSheetView(store: transactionStore)
                .environment(\.calendar, selectedCalendar.calendar)
                .environment(\.locale, Locale(identifier: selectedCalendar.localeIdentifier))
        }
        .environment(\.calendar, selectedCalendar.calendar)
        .environment(\.locale, Locale(identifier: selectedCalendar.localeIdentifier))
        .onChange(of: currencyRawValue) { _, _ in
            refreshViewData()
        }
        .onChange(of: calendarRawValue) { _, _ in
            refreshViewData()
        }
    }

    private func refreshViewData() {
        overviewViewModel.load()
        historyViewModel.load()
    }
}

#Preview {
    RootView()
}
