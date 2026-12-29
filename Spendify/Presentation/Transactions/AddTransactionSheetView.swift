import SwiftUI

struct AddTransactionSheetView: View {
    enum EntryMode: String, CaseIterable, Identifiable {
        case manual = "Manual"
        case sms = "Bank SMS"

        var id: String { rawValue }
    }

    let store: TransactionStore
    @AppStorage(DemoData.storageKey) private var demo = false
    @Environment(\.dismiss) private var dismiss

    @State private var mode: EntryMode

    init(store: TransactionStore, mode: EntryMode = .manual) {
        self.store = store
        _mode = State(initialValue: mode)
    }

    @State private var manualTitle = ""
    @State private var manualAmount = ""
    @State private var manualType: TransactionType = .expense
    @State private var manualBank: TransactionBank = .manual
    @State private var manualDate = Date()

    @State private var smsText = ""
    @State private var smsDetectedTransaction: BudgetTransaction?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var errorMessage = ""
    @State private var saving = false
    @State private var showError = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    InputSwitch(mode: $mode)
                        .zIndex(1)
                        .padding(.horizontal, 18).padding(.top, 10)
                        .background(Color.ink)

                    switch mode {
                    case .manual:
                        TransactionFields(title: $manualTitle, amount: $manualAmount, type: $manualType,
                                          bank: $manualBank, date: $manualDate)
                    case .sms:
                        BankMessageFields(text: $smsText, transaction: $smsDetectedTransaction)
                    }
                }
            }
            .pageBackground()
            .selectionPulse(mode)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: mode)
            .scrollDismissesKeyboard(.interactively)
            .entryTitle(demo ? "New demo entry" : "New entry", leading: .cancel) {
                Button(action: addTransaction) {
                    Image(systemName: "checkmark").consoleKey()
                }
                .accessibilityLabel("Add")
                .disabled(mode == .sms && smsDetectedTransaction == nil)
                .opacity(mode == .sms && smsDetectedTransaction == nil ? 0.35 : 1)
            }
            .disabled(saving)
            .interactiveDismissDisabled(saving)
            .onChange(of: showError) { _, showing in if showing { Tactile.notify(.error) } }
            .alert("Could Not Add Transaction", isPresented: $showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
        }
        .presentationDragIndicator(.visible)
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

        save(transaction)
    }

    private func addFromSMS() {
        guard let transaction = BankSMSParser.parse(smsText) else {
            show(message: "SMS format is not recognized. Supported banks: Saman, Blu, Mellat, Resalat.")
            return
        }

        save(transaction)
    }

    private func save(_ transaction: BudgetTransaction) {
        guard !saving else { return }
        saving = true
        Task {
            defer { saving = false }
            do {
                try await store.persistence.add(transaction)
                Tactile.notify(.success)
                dismiss()
            } catch {
                show(message: error.localizedDescription)
            }
        }
    }

    private func show(message: String) {
        errorMessage = message
        showError = true
    }
}

#Preview {
    AddTransactionSheetView(store: TransactionStore())
}
