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
        guard let amount = TransactionInputParser.parseAmount(manualAmount), amount > 0 else {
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
}

#Preview {
    AddTransactionSheetView(store: TransactionStore())
}
