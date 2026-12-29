import SwiftUI

struct TransactionFields: View {
    @Namespace private var typeSelection
    @Binding var title: String
    @Binding var amount: String
    @Binding var type: TransactionType
    @Binding var bank: TransactionBank
    @Binding var date: Date
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var textSize
    @AppStorage(AppCurrency.storageKey) private var currency = AppCurrency.defaultCurrency.rawValue

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 18) {
                HStack {
                    ConsoleLabel("Amount")
                    Spacer()
                    Text(currency.uppercased()).font(.system(.caption, design: .monospaced, weight: .bold)).foregroundStyle(Color.lime)
                }
                TextField("0", text: $amount, prompt: Text("0").foregroundColor(.gray))
                    .tint(.lime)
                    .font(amount.ledgerFont(.largeTitle.bold(), size: 36, relativeTo: .largeTitle))
                    .minimumScaleFactor(0.52)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.center)
                    .accessibilityLabel("Amount")
                let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout(spacing: 6))
                layout {
                    ForEach(TransactionType.allCases, id: \.self) { choice in
                        Button {
                            withAnimation(reduceMotion ? nil : .snappy) { type = choice }
                        } label: {
                            VStack(spacing: 6) {
                                Image(systemName: choice.arrow).font(.headline).frame(height: 23)
                                Text(choice.label).font(.system(.caption, design: .monospaced, weight: .semibold))
                            }
                            .foregroundStyle(type == choice ? Color.ink : Color.paper)
                            .padding(.vertical, 11)
                            .frame(maxWidth: .infinity)
                            .background {
                                RoundedRectangle(cornerRadius: 16).fill(Color.console).stroke(.white.opacity(0.12))
                                if type == choice {
                                    RoundedRectangle(cornerRadius: 16)
                                        .fill(choice.color)
                                        .matchedGeometryEffect(id: "type", in: typeSelection)
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(type == choice ? .isSelected : [])
                    }
                }
                .selectionPulse(type)
            }
            .padding(20)
            .consoleHeader()

            VStack(spacing: 16) {
                HStack {
                    BadgeIcon(symbol: "text.alignleft", size: 32)
                    TextField("Title (optional)", text: $title).font(title.ledgerFont(.body))
                }
                Divider()
                HStack {
                    if TransactionBank.supportedBalanceBanks.contains(bank) {
                        BankMark(bank: bank).frame(width: 32, height: 32)
                    } else {
                        BadgeIcon(symbol: "building.columns", color: bank.color, size: 32)
                    }
                    Text("Bank")
                    Spacer()
                    Picker("Bank", selection: $bank) {
                        ForEach(TransactionBank.manualSelectableCases, id: \.self) { Text($0.label).tag($0) }
                        if bank == .unknown { Text("Unknown").tag(TransactionBank.unknown) }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                }
                Divider()
                DatePicker(selection: $date) {
                    HStack {
                        BadgeIcon(symbol: "calendar", color: .ocean, size: 32)
                        Text("Date")
                    }
                }
            }
            .selectionPulse(bank)
            .padding(16).panel().padding(18)
        }
    }
}

struct BankMessageFields: View {
    @Binding var text: String
    @Binding var transaction: BudgetTransaction?
    var testing = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    ConsoleLabel("Bank SMS")
                    Spacer()
                    if !text.isEmpty { Button("Clear") { text = "" }.tint(.lime) }
                }
                TextEditor(text: $text)
                    .font(text.ledgerFont(.body))
                    .frame(minHeight: 136)
                    .multilineTextAlignment(text.isEmpty ? .leading : .trailing)
                    .environment(\.layoutDirection, .leftToRight)
                    .accessibilityLabel("Bank message")
                    .overlay(alignment: .topLeading) {
                        if text.isEmpty {
                            Text("Paste the full bank message here")
                                .foregroundStyle(.secondary)
                                .padding(.top, 8).padding(.leading, 5)
                                .allowsHitTesting(false)
                        }
                    }
                    .onChange(of: text, initial: true) { _, value in
                        transaction = value.isEmpty ? nil : BankSMSParser.parse(value)
                    }
                    .scrollContentBackground(.hidden)
                    .padding(10)
                    .background(Color.console, in: RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.white.opacity(0.12)))
                    .tint(.lime)
            }
            .padding(20)
            .consoleHeader()
            Text(testing ? "Preview only. Nothing is saved." : "Check the details below before adding the transaction.")
                .font(.footnote.monospaced()).foregroundStyle(.secondary)
                .padding(18)
            VStack(alignment: .leading, spacing: 14) {
                if let tx = transaction {
                    let money = CurrencyFormatter()
                    HStack(spacing: 12) {
                        BadgeIcon(symbol: "checkmark")
                        VStack(alignment: .leading, spacing: 4) {
                            Text(tx.name).font(tx.name.ledgerFont(.headline))
                            Text("\(tx.bank.label) · \(tx.type.label)").font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                    LabeledContent("Amount") { MoneyText(value: money.string(from: tx.amount), font: .body) }
                    if let balance = tx.balanceAfterTransaction {
                        LabeledContent("Balance after") { MoneyText(value: money.string(from: balance), font: .body) }
                    }
                    let timestamp = AppFormatters().dateTimeText(tx.date, appCalendar: .current)
                    LabeledContent("Date") { Text(timestamp).font(timestamp.ledgerFont(.body)) }
                } else {
                    let empty = text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    HStack(spacing: 12) {
                        BadgeIcon(symbol: empty ? "message" : "waveform", color: empty ? .ocean : .lime)
                        VStack(alignment: .leading, spacing: 5) {
                            Text(empty ? "Supported banks" : "No transaction found").font(.headline)
                            Text(empty ? "Saman, Blu, Mellat and Resalat" : "Check the message. Verification codes and failed payments are excluded.")
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16).panel().padding(.horizontal, 18)
        }
        .animation(reduceMotion ? nil : .snappy, value: transaction != nil)
    }
}
