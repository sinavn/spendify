import SwiftUI

struct SettingsView: View {
    @State private var notificationsEnabled = true
    @State private var hapticsEnabled = true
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

            Section {
                LabeledContent("App version", value: "1.0")
            }
        }
        .navigationTitle("Settings")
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

#Preview {
    NavigationStack {
        SettingsView()
    }
}
