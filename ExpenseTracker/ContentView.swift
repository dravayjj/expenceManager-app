import SwiftUI

struct ContentView: View {
    @EnvironmentObject var authManager: AuthManager
    @EnvironmentObject var dataStore: ExpenseDataStore

    var body: some View {
        TabView {
            DayView()
                .tabItem { Label("Today", systemImage: "calendar") }

            MonthlyView()
                .tabItem { Label("Monthly", systemImage: "calendar.badge.clock") }

            AddExpenseView()
                .tabItem { Label("Add", systemImage: "plus.circle.fill") }

            StatisticsView()
                .tabItem { Label("Stats", systemImage: "chart.pie.fill") }

            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }
        }
        .accentColor(.indigo)
        // Daily budget alert
        .alert("🚨 Daily Limit Exceeded!", isPresented: $dataStore.showDailyAlert) {
            Button("Got it, I'll be careful!", role: .cancel) {
                dataStore.showDailyAlert = false
            }
        } message: {
            Text("You are \(dataStore.currency.format(dataStore.alertOverAmount)) over your daily limit of \(dataStore.currency.format(dataStore.dailyBudget)).\n\nStop wasting money and start saving! 💸")
        }
        // Monthly budget alert
        .alert("🚨 Monthly Budget Exceeded!", isPresented: $dataStore.showMonthlyAlert) {
            Button("Got it, I'll be careful!", role: .cancel) {
                dataStore.showMonthlyAlert = false
            }
        } message: {
            Text("You are \(dataStore.currency.format(dataStore.alertOverAmount)) over your monthly budget of \(dataStore.currency.format(dataStore.monthlyBudget)).\n\nStop wasting money and start saving! 💸")
        }
    }
}
