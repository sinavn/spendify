import SwiftUI

struct SettingsView: View {
    @State private var notificationsEnabled = true
    @State private var hapticsEnabled = true
    @State private var isSMSTesterPresented = false
    @AppStorage(AppCurrency.storageKey) private var currencyRawValue = AppCurrency.defaultCurrency.rawValue
    @AppStorage(AppCalendar.storageKey) private var calendarRawValue = AppCalendar.defaultCalendar.rawValue

    var body: some View {
        Form {
            Section("General") {
                Toggle("Notifications", isOn: $notificationsEnabled)
                Toggle("Haptics", isOn: $hapticsEnabled)
            }

            Section("Calendar") {
                Picker("Date Calendar", selection: selectedCalendarBinding) {
                    ForEach(AppCalendar.allCases) { calendar in
                        Text(calendar.displayName).tag(calendar)
                    }
                }
            }

            Section("Currency") {
                Picker("Display Currency", selection: selectedCurrencyBinding) {
                    ForEach(AppCurrency.allCases) { currency in
                        Text(currency.displayName).tag(currency)
                    }
                }
            }

            Section("Integrations") {
                Text("Apple Shortcuts integration will be added next.")
            }

            Section("Tools") {
                Button {
                    isSMSTesterPresented = true
                } label: {
                    Label("SMS Parser Tester", systemImage: "message.badge.waveform")
                }

                Text("Open a tester sheet to paste SMS and inspect parser output.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section {
                LabeledContent("App version", value: "1.0")
            }
        }
        .navigationTitle("Settings")
        .sheet(isPresented: $isSMSTesterPresented) {
            NavigationStack {
                SMSParserTesterSheetView()
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
    }

    private var selectedCurrencyBinding: Binding<AppCurrency> {
        Binding(
            get: { AppCurrency(rawValue: currencyRawValue) ?? .defaultCurrency },
            set: { currencyRawValue = $0.rawValue }
        )
    }

    private var selectedCalendarBinding: Binding<AppCalendar> {
        Binding(
            get: { AppCalendar(rawValue: calendarRawValue) ?? .defaultCalendar },
            set: { calendarRawValue = $0.rawValue }
        )
    }
}

private struct SMSParserTesterSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var smsInput = ""
    @State private var detectedTransaction: BudgetTransaction?
    @State private var hasTriedParsing = false
    @AppStorage(AppCalendar.storageKey) private var calendarRawValue = AppCalendar.defaultCalendar.rawValue

    var body: some View {
        Form {
            Section("Paste SMS") {
                TextEditor(text: $smsInput)
                    .frame(minHeight: 180)
                    .onChange(of: smsInput) { _ in
                        parseSMS()
                    }
                    .overlay(alignment: .topLeading) {
                        if smsInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Text("Paste full bank SMS text here...")
                                .foregroundStyle(.secondary)
                                .padding(.top, 8)
                                .padding(.leading, 5)
                        }
                    }

                Text("The parser runs automatically as you type.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section("Detection Result") {
                if let transaction = detectedTransaction {
                    Label("Detected", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    LabeledContent("Bank", value: transaction.bank.label)
                    LabeledContent("Type", value: transaction.type.label)
                    LabeledContent("Title", value: transaction.name)
                    LabeledContent("Amount", value: CurrencyFormatter().string(from: transaction.amount))
                    if let balanceAfter = transaction.balanceAfterTransaction {
                        LabeledContent("Balance After", value: CurrencyFormatter().string(from: balanceAfter))
                    }
                    LabeledContent("Date", value: formattedDate(for: transaction.date))
                } else if hasTriedParsing {
                    Label("Not recognized", systemImage: "xmark.circle.fill")
                        .foregroundStyle(.orange)
                    Text("No supported transaction was detected (OTP/2FA or unsupported SMS format).")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    Text("Paste an SMS to see detected transaction details.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("SMS Parser Tester")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Done") {
                    dismiss()
                }
            }

            ToolbarItem(placement: .primaryAction) {
                Button("Clear") {
                    clear()
                }
                .disabled(smsInput.isEmpty && detectedTransaction == nil)
            }
        }
    }

    private var selectedCalendar: AppCalendar {
        AppCalendar(rawValue: calendarRawValue) ?? .defaultCalendar
    }

    private func parseSMS() {
        let sms = smsInput.trimmingCharacters(in: .whitespacesAndNewlines)
        hasTriedParsing = !sms.isEmpty
        detectedTransaction = sms.isEmpty ? nil : BankSMSParser.parse(sms)
    }

    private func clear() {
        smsInput = ""
        detectedTransaction = nil
        hasTriedParsing = false
    }

    private func formattedDate(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = selectedCalendar.calendar
        formatter.locale = Locale(identifier: selectedCalendar.localeIdentifier)
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
}
