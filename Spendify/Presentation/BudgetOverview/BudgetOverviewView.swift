import SwiftUI

struct BudgetOverviewView: View {
    @ObservedObject var viewModel: BudgetOverviewViewModel
    let store: TransactionStore
    let entryNamespace: Namespace.ID
    let onEntry: (AddTransactionSheetView.EntryMode) -> Void
    @Namespace private var cards
    let isActive: Bool
    var showHistory: (TransactionBank?) -> Void
    @State private var editingTransaction: BudgetTransaction?
    @State private var focus: TransactionBank?
    @State private var pulse = 0
    @State private var scroll = OverviewScroll()
    private var orbitBanks: [BankBalanceViewData] { data.bankBalances.filter { $0.balance > 0 } }
    private var focusedBank: BankBalanceViewData? { orbitBanks.first { $0.bank == focus } }
    @State private var hidden = false
    @State private var onScreen = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var textSize
    private var data: BudgetOverviewViewData { viewModel.viewData }
    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 12), count: textSize.isAccessibilitySize ? 1 : 2)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                header
                VStack(alignment: .leading, spacing: 24) {
                    quickActions
                    if !data.bankBalances.isEmpty { banks }
                    recent
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 22)
                .frame(maxWidth: 760)
            }
        }
        .pageBackground()
        .onScrollGeometryChange(for: CGFloat.self) { geometry in
            let offset = geometry.contentOffset.y + geometry.contentInsets.top
            let height = min(480, geometry.containerSize.width) / 1.4
            return min(1.5, max(-0.5, offset / max(1, height)))
        } action: { _, position in
            scroll.position = position
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            OverviewBar(scroll: scroll, period: viewModel.selectedTotalsPeriod.label,
                        bank: focusedBank?.bankLabel, amount: focusedBank?.balanceText ?? data.balanceText,
                        hidden: $hidden, cycle: cycleBank) {
                periodMenu
            }
        }
        .navigationDestination(for: ActivityScope.self) { scope in
            ActivityDetailView(scope: scope, period: viewModel.selectedTotalsPeriod,
                               initialAmount: data.amount(for: scope), store: store, hidden: $hidden)
                .cardZoom(scope, in: cards)
        }
        .consoleChrome()
        .onAppear { onScreen = true }
        .onDisappear { onScreen = false }
        .sheet(item: $editingTransaction) { transaction in
            EditTransactionSheetView(transaction: transaction) { updated in
                try await store.persistence.update(updated)
            }
        }
        .selectionPulse(viewModel.selectedTotalsPeriod)
        .selectionPulse(hidden)
        .animation(reduceMotion ? nil : .snappy, value: data.transactions.map(\.id))
        .animation(reduceMotion ? nil : .snappy, value: data.bankBalances.map(\.id))
    }

    private var periodMenu: some View {
        Menu {
            Picker("Totals period", selection: Binding(get: { viewModel.selectedTotalsPeriod },
                                                      set: viewModel.selectTotalsPeriod)) {
                ForEach(OverviewTotalsPeriod.allCases) { Text($0.label).tag($0) }
            }
        } label: {
            Image(systemName: "line.3.horizontal.decrease").consoleKey()
        }
        .accessibilityLabel("Select totals period")
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            BalanceOrbit(active: isActive && onScreen && editingTransaction == nil,
                         banks: orbitBanks, focus: focus, hidden: hidden, pulseID: pulse)
                .aspectRatio(1.40, contentMode: .fit)
                .overlay {
                    GeometryReader { proxy in
                        MoneyText(value: focusedBank?.balanceText ?? data.balanceText, font: .title.weight(.semibold), size: 30)
                            .frame(width: proxy.size.width * 0.52, height: proxy.size.height * 0.19)
                            .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
                        ConsoleLabel(focusedBank?.bankLabel ?? "Balance")
                            .dynamicTypeSize(...DynamicTypeSize.xLarge)
                            .position(x: proxy.size.width / 2, y: proxy.size.height * 0.398)
                    }
                    .modifier(AmountMotion(scroll: scroll))
                    .allowsHitTesting(false)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(focusedBank?.bankLabel ?? "Total balance")
                    .accessibilityValue(hidden ? "Hidden" : (focusedBank?.balanceText ?? data.balanceText))
                }
                .modifier(OrbitMotion(scroll: scroll))
                .frame(maxWidth: 480)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .contentShape(Rectangle())
                .onTapGesture(perform: cycleBank)
                .accessibilityAction(named: "Cycle bank balances", cycleBank)

            let layout = textSize >= .xxLarge ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 7))
            layout {
                metric(.income, "Income", data.incomeText)
                metric(.expense, "Spent", data.spentText)
                metric(.transfer, "Transfers", data.transferText)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 24)
        }
        .consoleHeader()
        .environment(\.hideAmounts, hidden)
        .onChange(of: viewModel.selectedTotalsPeriod) { focus = nil }
        .onChange(of: orbitBanks.map(\.bank)) { focus = nil }
    }

    private func cycleBank() {
        let next = (orbitBanks.firstIndex { $0.bank == focus } ?? -1) + 1
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.32)) {
            focus = next < orbitBanks.count ? orbitBanks[next].bank : nil
            pulse += 1
        }
        Tactile.impact()
    }

    private func metric(_ type: TransactionType, _ title: String, _ value: String) -> some View {
        let scope = ActivityScope.metric(type)
        return NavigationLink(value: scope) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 4) {
                    Image(systemName: type.arrow).foregroundStyle(type.color)
                    Text(title).lineLimit(1).minimumScaleFactor(0.75)
                }
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.white.opacity(0.76))
                MoneyText(value: value, font: .subheadline.weight(.medium), size: 16)
                    .foregroundStyle(Color.paper)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 10).padding(.vertical, 11)
            .background(Color.console, in: RoundedRectangle(cornerRadius: 17))
            .overlay(RoundedRectangle(cornerRadius: 17).strokeBorder(.white.opacity(0.11)))
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(KeyPress())
        .matchedTransitionSource(id: scope, in: cards) { $0.clipShape(.rect(cornerRadius: 17)) }
    }

    private var quickActions: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Quick actions").font(.headline.monospaced())
                Spacer()
                Button { showHistory(nil) } label: {
                    Text("History →").font(.footnote.monospaced()).foregroundStyle(Color.secondary)
                }
                .buttonStyle(KeyPress())
            }
            LazyVGrid(columns: columns, spacing: 12) {
                action("Add entry", "Manual input", "plus", "01", false, .manual)
                action("Bank SMS", "Paste message", "message", "02", true, .sms)
            }
        }
    }

    private func action(_ title: String, _ caption: String, _ icon: String, _ code: String,
                        _ inverse: Bool, _ mode: AddTransactionSheetView.EntryMode) -> some View {
        Button { onEntry(mode) } label: {
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .top) {
                    Image(systemName: icon).font(.body.weight(.medium))
                        .foregroundStyle(inverse ? Color.ink : Color.white)
                        .frame(width: 36, height: 36)
                        .background(inverse ? Color.lime : Color.ink, in: RoundedRectangle(cornerRadius: 12))
                    Spacer()
                    Text(code).font(.caption.monospaced()).opacity(0.6)
                }
                .padding(.bottom, 13)
                Text(title).font(.headline.monospaced())
                Text(caption).font(.caption.monospaced()).opacity(0.7)
            }
            .padding(15)
            .foregroundStyle(inverse ? Color.white : Color.ink)
            .background(inverse ? Color.ink : Color.paper, in: RoundedRectangle(cornerRadius: 23))
            .overlay(RoundedRectangle(cornerRadius: 23).strokeBorder(Color.primary.opacity(0.09)))
        }
        .buttonStyle(KeyPress())
        .matchedTransitionSource(id: mode.id, in: entryNamespace) { $0.clipShape(.rect(cornerRadius: 23)) }
    }

    private var banks: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Bank balances").font(.headline.monospaced())
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(data.bankBalances) { item in
                    let scope = ActivityScope.bank(item.bank)
                    NavigationLink(value: scope) {
                        VStack(alignment: .leading, spacing: 9) {
                            HStack {
                                BankMark(bank: item.bank).frame(width: 28, height: 28)
                                Text(item.bankLabel).font(.subheadline.monospaced())
                                Spacer()
                                Image(systemName: "arrow.up.right").font(.caption)
                            }
                            MoneyText(value: item.balanceText, font: .headline)
                            Text(item.updatedAtText).font(item.updatedAtText.ledgerFont(.caption, size: 13, relativeTo: .caption)).foregroundStyle(.secondary)
                        }
                        .padding(15)
                        .panel()
                    }
                    .buttonStyle(KeyPress())
                    .matchedTransitionSource(id: scope, in: cards) { $0.clipShape(.rect(cornerRadius: 22)) }
                    .accessibilityHint("View transactions for this bank")
                }
            }
            .environment(\.hideAmounts, hidden)
        }
    }

    private var recent: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Recent activity").font(.headline.monospaced())
                Spacer()
                if !data.transactions.isEmpty {
                    Button("View all →") { showHistory(nil) }.font(.footnote.monospaced())
                }
            }
            if data.transactions.isEmpty {
                Text("Add an entry or paste a bank SMS to start your history.")
                    .font(.subheadline.monospaced()).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                VStack(spacing: 0) {
                    ForEach(data.transactions) { item in
                        if item.id != data.transactions.first?.id { Divider().padding(.leading, 54) }
                        NavigationLink {
                            TransactionDetailView(item: item, store: store)
                                .environment(\.hideAmounts, hidden)
                                .cardZoom(item.id, in: cards)
                        } label: {
                            TransactionRowView(item: item, recent: true)
                                .environment(\.hideAmounts, hidden)
                                .padding(.vertical, 8)
                        }
                        .buttonStyle(KeyPress())
                        .matchedTransitionSource(id: item.id, in: cards)
                        .contextMenu {
                            Button("Edit", systemImage: "pencil") { editingTransaction = store.transaction(id: item.id) }
                            Button("Delete", systemImage: "trash", role: .destructive) { store.delete(id: item.id) }
                        }
                    }
                }
                .padding(.horizontal, 15)
                .panel()
            }
        }
    }
}
