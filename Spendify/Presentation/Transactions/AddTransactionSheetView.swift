import SwiftUI

struct AddTransactionSheetView: View {
    enum EntryMode: String, CaseIterable, Identifiable {
        case manual = "Manual"
        case sms = "Bank SMS"

        var id: String { rawValue }
    }

    let store: TransactionStore
    @Environment(\.dismiss) private var dismiss

    @State private var mode: EntryMode = .manual

    @State private var manualTitle = ""
    @State private var manualAmount = ""
    @State private var manualType: TransactionType = .expense
    @State private var manualBank: TransactionBank = .manual
    @State private var manualDate = Date()

    @State private var smsText = ""
    @State private var errorMessage = ""
    @State private var showError = false

    var body: some View {
        NavigationStack {
            Form {
                Picker("Input", selection: $mode) {
                    ForEach(EntryMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)

                switch mode {
                case .manual:
                    manualSection
                case .sms:
                    smsSection
                }
            }
            .navigationTitle("Add Transaction")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        addTransaction()
                    }
                }
            }
            .alert("Could Not Add Transaction", isPresented: $showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
        }
    }

    @ViewBuilder
    private var manualSection: some View {
        Section("Manual") {
            TextField("Title", text: $manualTitle)
            TextField("Amount", text: $manualAmount)
                .keyboardType(.decimalPad)

            Picker("Type", selection: $manualType) {
                ForEach(TransactionType.allCases, id: \.rawValue) { type in
                    Text(type.label).tag(type)
                }
            }

            Picker("Bank", selection: $manualBank) {
                ForEach(TransactionBank.manualSelectableCases, id: \.rawValue) { bank in
                    Text(bank.label).tag(bank)
                }
            }

            DatePicker("Date", selection: $manualDate)
        }
    }

    @ViewBuilder
    private var smsSection: some View {
        Section("Paste Bank SMS") {
            TextEditor(text: $smsText)
                .frame(minHeight: 180)
        }
        Section {
            Text("Paste the full SMS text exactly as received from the bank.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private func addTransaction() {
        switch mode {
        case .manual:
            addManualTransaction()
        case .sms:
            addFromSMS()
        }
    }

    private func addManualTransaction() {
        guard let amount = parseAmount(manualAmount), amount > 0 else {
            show(message: "Enter a valid amount.")
            return
        }

        let title = manualTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let transaction = BudgetTransaction(
            name: title.isEmpty ? manualType.label : title,
            amount: amount,
            date: manualDate,
            type: manualType,
            bank: manualBank
        )

        store.add(transaction)
        dismiss()
    }

    private func addFromSMS() {
        guard let transaction = BankSMSParser.parse(smsText) else {
            show(message: "SMS format is not recognized. Supported banks: Saman, Blu, Mellat, Resalat.")
            return
        }

        store.add(transaction)
        dismiss()
    }

    private func show(message: String) {
        errorMessage = message
        showError = true
    }

    private func parseAmount(_ raw: String) -> Double? {
        let normalized = normalizeDigits(raw)
        let cleaned = normalized
            .replacingOccurrences(of: ",", with: "")
            .replacingOccurrences(of: " ", with: "")

        return Double(cleaned)
    }

    private func normalizeDigits(_ text: String) -> String {
        let scalarMap: [UnicodeScalar: UnicodeScalar] = [
            "\u{06F0}": "0", "\u{06F1}": "1", "\u{06F2}": "2", "\u{06F3}": "3", "\u{06F4}": "4",
            "\u{06F5}": "5", "\u{06F6}": "6", "\u{06F7}": "7", "\u{06F8}": "8", "\u{06F9}": "9",
            "\u{0660}": "0", "\u{0661}": "1", "\u{0662}": "2", "\u{0663}": "3", "\u{0664}": "4",
            "\u{0665}": "5", "\u{0666}": "6", "\u{0667}": "7", "\u{0668}": "8", "\u{0669}": "9",
            "\u{066C}": ",", "\u{060C}": ","
        ]

        return String(String.UnicodeScalarView(text.unicodeScalars.map { scalarMap[$0] ?? $0 }))
    }
}

#Preview {
    AddTransactionSheetView(store: TransactionStore())
}
