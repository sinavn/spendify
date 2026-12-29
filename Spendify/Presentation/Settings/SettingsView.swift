import SwiftUI

struct SettingsView: View {
    @AppStorage(DemoData.storageKey) private var demo = false
    @AppStorage("hapticsEnabled") private var hapticsEnabled = true
    @Environment(\.dynamicTypeSize) private var textSize
    @Namespace private var sheets
    @State private var isSMSTesterPresented = false
    @AppStorage(AppCurrency.storageKey) private var currency = AppCurrency.defaultCurrency
    @AppStorage(AppCalendar.storageKey) private var calendar = AppCalendar.defaultCalendar

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 10) {
                    ConsoleLabel("Display preview")
                    MoneyText(value: CurrencyFormatter(currency: currency).string(from: 1250000),
                              font: .title.weight(.semibold), size: 30)
                    let sample = AppFormatters().detailDateText(Date(), appCalendar: calendar)
                    Text(sample).font(sample.ledgerFont(.subheadline, size: 16))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 22).padding(.top, 12).padding(.bottom, 25)
                .consoleHeader()

                VStack(alignment: .leading, spacing: 12) {
                    VStack(alignment: .leading, spacing: 10) {
                        Toggle(isOn: $demo) {
                            setting("Demo data", "eye.slash", .lime)
                        }
                        Text("Show sample transactions across the app. Demo edits reset on exit or relaunch. Shortcuts still save to your real history.")
                            .font(.footnote.monospaced()).foregroundStyle(.secondary)
                    }
                    .padding(16).panel()
                    Text("Preferences").font(.headline.monospaced())
                    VStack(spacing: 14) {
                        preference("Calendar", "calendar", .ocean, value: calendar.displayName) {
                            Picker("Calendar", selection: $calendar) {
                                ForEach(AppCalendar.allCases) { Text($0.displayName).font($0.displayName.ledgerFont(.body)).tag($0) }
                            }
                        }
                        Divider()
                        preference("Currency", "banknote", .lime, value: currency.displayName) {
                            Picker("Currency", selection: $currency) {
                                ForEach(AppCurrency.allCases) { Text($0.displayName).font($0.displayName.ledgerFont(.body)).tag($0) }
                            }
                        }
                        Divider()
                        Toggle(isOn: $hapticsEnabled) {
                            setting("Haptics", "waveform", .signal)
                        }
                        .sensoryFeedback(.impact, trigger: hapticsEnabled) { _, enabled in enabled }
                    }
                    .padding(16).panel()
                    Text("Currency changes the display only. Amounts aren’t converted.")
                        .font(.footnote).foregroundStyle(.secondary)
                    Text("Bank SMS").font(.headline.monospaced()).padding(.top, 12)
                    VStack(spacing: 14) {
                        Button {
                            isSMSTesterPresented = true
                        } label: {
                            HStack {
                                setting("Test a bank SMS", "message", .lime)
                                Spacer()
                                Image(systemName: "chevron.forward").font(.system(.caption, design: .monospaced, weight: .bold)).foregroundStyle(.secondary)
                            }
                        }
                        .buttonStyle(.plain)
                        .matchedTransitionSource(id: "tester", in: sheets)
                        Divider()
                        DisclosureGroup {
                            Text("In Shortcuts, add the Spendify action “Parse Bank SMS” and pass the message text to it. Running the shortcut saves a recognized transaction.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .padding(.vertical, 5)
                        } label: {
                            setting("Apple Shortcuts", "square.stack.3d.up", .ocean)
                        }
                    }
                    .padding(16).panel()
                    Text("Spendify · Version \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0")")
                        .font(.footnote.monospaced())
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 16)
                }
                .frame(maxWidth: 760)
                .padding(20)
            }
        }
        .pageBackground()
        .selectionPulse(calendar)
        .selectionPulse(currency)
        .entryTitle("Settings")
        .sheet(isPresented: $isSMSTesterPresented) {
            SMSParserTesterSheetView().cardZoom("tester", in: sheets)
        }
    }

    private func preference<Options: View>(_ title: String, _ icon: String, _ color: Color,
                                           value: String, @ViewBuilder options: () -> Options) -> some View {
        Menu {
            options().pickerStyle(.inline)
        } label: {
            HStack(spacing: 12) {
                BadgeIcon(symbol: icon, color: color, size: 34)
                let layout = textSize >= .xxLarge ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
                layout {
                    Text(title).foregroundStyle(.primary).fixedSize(horizontal: true, vertical: false)
                    Text(value)
                        .font(value.ledgerFont(.subheadline, size: 16))
                        .foregroundStyle(Color.brand)
                        .multilineTextAlignment(textSize >= .xxLarge ? .leading : .trailing)
                        .frame(maxWidth: .infinity, alignment: textSize >= .xxLarge ? .leading : .trailing)
                }
                Image(systemName: "chevron.up.chevron.down").font(.system(.caption, design: .monospaced, weight: .bold)).foregroundStyle(Color.brand)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func setting(_ title: String, _ symbol: String, _ color: Color) -> some View {
        HStack(spacing: 12) {
            BadgeIcon(symbol: symbol, color: color, size: 34)
            Text(title)
        }
    }
}

struct SMSParserTesterSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var smsInput = ""
    @State private var detectedTransaction: BudgetTransaction?

    var body: some View {
        NavigationStack {
            ScrollView {
                BankMessageFields(text: $smsInput, transaction: $detectedTransaction, testing: true)
            }
            .pageBackground()
            .scrollDismissesKeyboard(.interactively)
            .entryTitle("SMS test") {
                Button { dismiss() } label: { Image(systemName: "checkmark").consoleKey() }
                    .accessibilityLabel("Done")
            }
        }
        .presentationDragIndicator(.visible)
    }
}
