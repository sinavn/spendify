import SwiftUI

struct RootView: View {
    @AppStorage(DemoData.storageKey) private var demo = false
    @State private var selectedTab: AppTab = .overview

    var body: some View {
        // Switch the store, navigation stacks, sheets and rendered snapshots together.
        // Keep the selected tab outside the session so the switch stays in Settings.
        DataSession(demo: demo, selectedTab: $selectedTab)
            .id(demo)
            .transition(.identity)
            .selectionPulse(demo)
    }
}

private struct DataSession: View {
    @StateObject private var store: TransactionStore
    @Binding var selectedTab: AppTab

    init(demo: Bool, selectedTab: Binding<AppTab>) {
        _selectedTab = selectedTab
        _store = StateObject(wrappedValue: TransactionStore(
            persistence: demo ? PersistenceController(demoAt: Date()) : .shared
        ))
    }

    var body: some View {
        RootContent(store: store, selectedTab: $selectedTab)
            .alert("Transaction Error", isPresented: Binding(
                get: { store.errorMessage != nil },
                set: { if !$0 { store.errorMessage = nil } }
            )) {
                Button("Reload") { store.reload() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text(store.errorMessage ?? "")
            }
    }
}

private struct RootContent: View {
    let transactionStore: TransactionStore
    @StateObject private var overviewViewModel: BudgetOverviewViewModel
    @StateObject private var historyViewModel: HistoryViewModel
    @Binding var selectedTab: AppTab
    @State private var historyPath = NavigationPath()
    @Namespace private var entries
    @State private var entryMode: AddTransactionSheetView.EntryMode?
    @AppStorage(AppCurrency.storageKey) private var currencyRawValue = AppCurrency.defaultCurrency.rawValue
    @AppStorage(AppCalendar.storageKey) private var calendarRawValue = AppCalendar.defaultCalendar.rawValue
    @State private var isAppBlurred : Bool = false
    init(store: TransactionStore, selectedTab: Binding<AppTab>) {
        _selectedTab = selectedTab
        transactionStore = store
        _overviewViewModel = StateObject(wrappedValue: BudgetOverviewViewModel(store: store))
        _historyViewModel = StateObject(wrappedValue: HistoryViewModel(store: store))
    }

    var body: some View {
        let selectedCalendar = AppCalendar(rawValue: calendarRawValue) ?? .defaultCalendar
        ZStack{
            TabView(selection: $selectedTab) {
                NavigationStack {
                    BudgetOverviewView(
                        viewModel: overviewViewModel,
                        store: transactionStore,
                        entryNamespace: entries,
                        onEntry: { entryMode = $0 },
                        isActive: selectedTab == .overview && entryMode == nil,
                        showHistory: { bank in
                            historyPath = NavigationPath()
                            historyViewModel.selectBank(bank)
                            selectedTab = .history
                        }
                    )
                }
                .tint(.lime)
                .tag(AppTab.overview)
                .tabItem { Label("Overview", systemImage: "square.grid.2x2.fill") }

                NavigationStack(path: $historyPath) {
                    HistoryView(
                        viewModel: historyViewModel,
                        store: transactionStore,
                        entryNamespace: entries,
                        onAddTap: { entryMode = .manual }
                    )
                }
                .tint(.lime)
                .tag(AppTab.history)
                .tabItem { Label("History", systemImage: "clock.arrow.circlepath") }

                NavigationStack {
                    SettingsView()
                }
                .tag(AppTab.settings)
                .tabItem { Label("Settings", systemImage: "gearshape") }
            }
            .selectionPulse(selectedTab)
            .onChange(of: entryMode) { _, mode in
                if mode != nil { Tactile.impact() }
            }
            if isAppBlurred {
                VisualEffectBlur(style: .dark)
                    .ignoresSafeArea()
            }
        }
        .onReceive(transactionStore.persistence.changes.receive(on: DispatchQueue.main)) { change in
            if case .deleted = change { Tactile.impact() }
        }
        .tint(.brand)
        .sheet(item: $entryMode) { mode in
            AddTransactionSheetView(store: transactionStore, mode: mode)
                .cardZoom(selectedTab == .overview ? mode.id : "historyAdd", in: entries)
                .tint(.brand)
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
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
            transactionStore.reload()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willResignActiveNotification)) { _ in
            isAppBlurred = true
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
            isAppBlurred = false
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

struct VisualEffectBlur:UIViewRepresentable{
    var style : UIBlurEffect.Style
    func makeUIView(context: Context) -> some UIView {
        UIVisualEffectView(effect: UIBlurEffect(style: style))
    }
    func updateUIView(_ uiView: UIViewType, context: Context) {}
}
