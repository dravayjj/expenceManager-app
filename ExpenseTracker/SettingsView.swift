import SwiftUI
import FirebaseAuth

struct SettingsView: View {
    @EnvironmentObject var authManager: AuthManager
    @EnvironmentObject var dataStore: ExpenseDataStore
    @State private var monthlyBudgetText = ""
    @State private var dailyBudgetText = ""
    @State private var showCurrencyPicker = false
    @State private var showClearAlert = false
    @State private var showSignOutAlert = false
    @State private var savedBadge = false

    var user: User? { Auth.auth().currentUser }

    var body: some View {
        NavigationView {
            List {

                // User Profile
                Section {
                    HStack(spacing: 14) {
                        if let photoURL = user?.photoURL {
                            AsyncImage(url: photoURL) { image in
                                image.resizable().scaledToFill()
                            } placeholder: {
                                Color.indigo
                            }
                            .frame(width: 52, height: 52)
                            .clipShape(Circle())
                        } else {
                            Circle()
                                .fill(Color.indigo)
                                .frame(width: 52, height: 52)
                                .overlay(
                                    Text(String((user?.displayName ?? "U").prefix(1)))
                                        .font(.title2).fontWeight(.bold).foregroundColor(.white)
                                )
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            Text(user?.displayName ?? "User")
                                .font(.headline)
                            Text(user?.email ?? "")
                                .font(.subheadline).foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical, 6)
                }

                // Currency
                Section {
                    Button {
                        showCurrencyPicker = true
                    } label: {
                        HStack {
                            Label("Currency", systemImage: "dollarsign.circle.fill")
                            Spacer()
                            Text("\(dataStore.currency.flag) \(dataStore.currency.symbol) \(dataStore.currency.rawValue)")
                                .foregroundColor(.secondary)
                            Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                        }
                    }
                    .foregroundColor(.primary)

                    Button {
                        detectCurrencyFromLocation()
                    } label: {
                        Label("Auto-detect from Location", systemImage: "location.fill")
                    }
                } header: { Text("Currency") }

                // Budgets
                Section {
                    HStack {
                        Label("Monthly Budget", systemImage: "calendar.badge.clock")
                        Spacer()
                        TextField("Amount", text: $monthlyBudgetText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 100)
                    }

                    HStack {
                        Label("Daily Limit", systemImage: "sun.max.fill")
                        Spacer()
                        TextField("Amount", text: $dailyBudgetText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 100)
                    }

                    Button {
                        saveBudgets()
                    } label: {
                        HStack {
                            Spacer()
                            Text(savedBadge ? "✓ Saved!" : "Save Budgets")
                                .fontWeight(.semibold)
                                .foregroundColor(savedBadge ? .green : .indigo)
                            Spacer()
                        }
                    }
                } header: { Text("Budgets (\(dataStore.currency.symbol))") }
                footer: { Text("You'll get a popup alert when you exceed your daily or monthly limit.") }

                // App Info
                Section {
                    HStack {
                        Label("Sync Status", systemImage: "arrow.triangle.2.circlepath")
                        Spacer()
                        HStack(spacing: 4) {
                            Circle().fill(Color.green).frame(width: 8, height: 8)
                            Text("Firebase").foregroundColor(.secondary)
                        }
                    }
                    HStack {
                        Label("Total Expenses", systemImage: "list.bullet")
                        Spacer()
                        Text("\(dataStore.expenses.count)").foregroundColor(.secondary)
                    }
                    HStack {
                        Label("Version", systemImage: "info.circle")
                        Spacer()
                        Text("2.0.0").foregroundColor(.secondary)
                    }
                } header: { Text("About") }

                // Danger Zone
                Section {
                    Button(role: .destructive) {
                        showClearAlert = true
                    } label: {
                        Label("Clear All Expenses", systemImage: "trash")
                    }

                    Button(role: .destructive) {
                        showSignOutAlert = true
                    } label: {
                        Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                    }
                } header: { Text("Account") }
            }
            .navigationTitle("Settings")
            .onAppear {
                monthlyBudgetText = String(format: "%.0f", dataStore.monthlyBudget)
                dailyBudgetText = String(format: "%.0f", dataStore.dailyBudget)
            }
            .sheet(isPresented: $showCurrencyPicker) {
                CurrencyPickerView()
            }
            .alert("Clear All Expenses?", isPresented: $showClearAlert) {
                Button("Clear All", role: .destructive) { dataStore.deleteAll() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will permanently delete all your \(dataStore.expenses.count) expense records. This cannot be undone.")
            }
            .alert("Sign Out?", isPresented: $showSignOutAlert) {
                Button("Sign Out", role: .destructive) { authManager.signOut() }
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    func saveBudgets() {
        if let m = Double(monthlyBudgetText), m > 0 { dataStore.monthlyBudget = m }
        if let d = Double(dailyBudgetText), d > 0 { dataStore.dailyBudget = d }
        dataStore.saveSettings()
        withAnimation { savedBadge = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            withAnimation { savedBadge = false }
        }
    }

    func detectCurrencyFromLocation() {
        // Detect from device locale
        let locale = Locale.current
        let region = locale.region?.identifier ?? ""
        let currencyMap: [String: Currency] = [
            "IN": .INR, "GB": .GBP, "DE": .EUR, "FR": .EUR,
            "IT": .EUR, "ES": .EUR, "JP": .JPY, "AU": .AUD,
            "CA": .CAD, "SG": .SGD, "AE": .AED, "CH": .CHF
        ]
        let detected = currencyMap[region] ?? .USD
        dataStore.currency = detected
        dataStore.saveSettings()
    }
}

// MARK: - Currency Picker
struct CurrencyPickerView: View {
    @EnvironmentObject var dataStore: ExpenseDataStore
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationView {
            List(Currency.allCases, id: \.self) { currency in
                Button {
                    dataStore.currency = currency
                    dataStore.saveSettings()
                    dismiss()
                } label: {
                    HStack(spacing: 14) {
                        Text(currency.flag).font(.title2)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(currency.name).font(.subheadline).foregroundColor(.primary)
                            Text(currency.rawValue).font(.caption).foregroundColor(.secondary)
                        }
                        Spacer()
                        Text(currency.symbol)
                            .font(.system(.body, design: .monospaced))
                            .foregroundColor(.secondary)
                        if dataStore.currency == currency {
                            Image(systemName: "checkmark").foregroundColor(.indigo)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("Select Currency")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
