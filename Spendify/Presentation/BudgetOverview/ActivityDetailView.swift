import SwiftUI

struct ActivityDetailView: View {
    let scope: ActivityScope
    let period: OverviewTotalsPeriod
    let initialAmount: String?
    let store: TransactionStore
    @Environment(\.locale) private var locale
    @Binding var hidden: Bool
    @State private var data: ActivityViewData?
    @State private var revision = 0
    @Namespace private var rows

    var body: some View {
        List {
            summary
                .listRowInsets(EdgeInsets())
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            if let data {
                if data.count == 0 {
                    ContentUnavailableView("No transactions", systemImage: "tray",
                                           description: Text("No matching entries for this period."))
                        .listRowBackground(Color.clear)
                } else {
                    ForEach(data.sections) { section in
                        Section {
                            ForEach(section.rows) { row in
                                NavigationLink {
                                    TransactionDetailView(item: row, store: store)
                                        .environment(\.hideAmounts, hidden)
                                        .cardZoom(row.id, in: rows)
                                } label: {
                                    HistoryRowView(item: row).equatable()
                                }
                                .matchedTransitionSource(id: row.id, in: rows)
                            }
                            .listRowBackground(Color.page)
                        } header: {
                            Text(section.title)
                                .font(section.title.ledgerFont(.headline))
                                .foregroundStyle(.primary).textCase(nil)
                        }
                    }
                }
            } else {
                ProgressView().frame(maxWidth: .infinity).listRowBackground(Color.clear)
            }
        }
        .listStyle(.plain)
        .contentMargins(.top, 0, for: .scrollContent)
        .pageBackground()
        .entryTitle(scope.title, leading: .back) {
            Button { hidden.toggle() } label: {
                Image(systemName: hidden ? "eye.slash" : "eye").consoleKey()
            }
            .accessibilityLabel(hidden ? "Reveal amounts" : "Hide amounts")
        }
        .environment(\.hideAmounts, hidden)
        .selectionPulse(hidden)
        .onReceive(store.$transactions.dropFirst()) { _ in revision += 1 }
        .task(id: revision) {
            guard let result = try? await ActivityViewData.render(store.transactions, scope: scope, period: period),
                  !Task.isCancelled else { return }
            data = result
        }
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                icon(scope, size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    ConsoleLabel(scope.isBank ? "Latest balance" : period.label)
                    if let value = data == nil ? initialAmount : data?.amount {
                        MoneyText(value: value, font: .title.bold(), size: 30)
                    } else {
                        Text("—").font(.title)
                    }
                }
            }
            if let data {
                if let stamp = data.updatedAt {
                    Text(stamp).font(stamp.ledgerFont(.caption, size: 14)).foregroundStyle(.secondary)
                }
                if !data.breakdown.isEmpty {
                    Divider().overlay(.white.opacity(0.18))
                    HStack {
                        Text(scope.isBank ? "All-time activity" : "By bank")
                        Spacer()
                        HStack(spacing: 6) {
                            countLabel(data.count)
                            Text(data.count == 1 ? "entry" : "entries")
                        }
                        .foregroundStyle(.white.opacity(0.78))
                    }
                    .font(.subheadline.monospaced())
                    ForEach(data.breakdown) { part in
                        HStack(spacing: 9) {
                            icon(part.id, size: 28)
                            Text(part.id.title).font(.subheadline.monospaced())
                            countLabel(part.count, prefix: "×")
                                .foregroundStyle(.white.opacity(0.78))
                            Spacer(minLength: 0)
                            MoneyText(value: part.total, font: .subheadline, size: 16)
                        }
                        .accessibilityElement(children: .combine)
                        if !hidden {
                            GeometryReader { box in
                                Rectangle().fill(part.id.tint).frame(width: box.size.width * part.share)
                            }
                            .frame(height: 3)
                            .background(Color.white.opacity(0.12))
                            .accessibilityHidden(true)
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 20).padding(.top, 14).padding(.bottom, 26)
        .consoleHeader()
        .environment(\.colorScheme, .dark)
    }

    private func countLabel(_ count: Int, prefix: String = "") -> some View {
        let label = prefix + count.formatted(.number.locale(locale))
        return Text(label).font(label.ledgerFont(.subheadline, size: 16)).lineLimit(1)
    }

    @ViewBuilder private func icon(_ key: ActivityScope, size: CGFloat) -> some View {
        switch key {
        case .bank(let bank) where TransactionBank.supportedBalanceBanks.contains(bank):
            BankMark(bank: bank).frame(width: size, height: size)
        case .bank:
            BadgeIcon(symbol: "building.columns", color: key.tint, size: size)
        case .metric(let type):
            BadgeIcon(symbol: type.arrow, color: key.tint, size: size)
        }
    }
}

private extension ActivityScope {
    var isBank: Bool {
        if case .bank = self { return true }
        return false
    }

    var tint: Color {
        switch self {
        case .bank(let bank): bank.color
        case .metric(let type): type.color
        }
    }
}
