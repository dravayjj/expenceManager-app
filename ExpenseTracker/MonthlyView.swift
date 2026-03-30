import SwiftUI

struct MonthlyView: View {
    @EnvironmentObject var dataStore: ExpenseDataStore
    @State private var editingExpense: Expense? = nil

    var monthTotal: Double { dataStore.thisMonthTotal }
    var remaining: Double { dataStore.monthlyBudget - monthTotal }
    var progress: Double { min(monthTotal / max(dataStore.monthlyBudget, 1), 1.0) }

    var progressColor: Color {
        if progress < 0.6 { return .green }
        if progress < 0.85 { return .orange }
        return .red
    }

    var avgPerDay: Double {
        let day = Calendar.current.component(.day, from: Date())
        return day > 0 ? monthTotal / Double(day) : 0
    }

    var bestDay: String {
        let totals = dataStore.monthlyDayTotals.filter { $0.amount > 0 }
        guard let best = totals.min(by: { $0.amount < $1.amount }) else { return "—" }
        let f = DateFormatter(); f.dateFormat = "MMM d"
        return f.string(from: Calendar.current.date(from: DateComponents(
            year: Calendar.current.component(.year, from: Date()),
            month: Calendar.current.component(.month, from: Date()),
            day: best.day))!)
    }

    var worstDay: String {
        let totals = dataStore.monthlyDayTotals.filter { $0.amount > 0 }
        guard let worst = totals.max(by: { $0.amount < $1.amount }) else { return "—" }
        let f = DateFormatter(); f.dateFormat = "MMM d"
        return f.string(from: Calendar.current.date(from: DateComponents(
            year: Calendar.current.component(.year, from: Date()),
            month: Calendar.current.component(.month, from: Date()),
            day: worst.day))!)
    }

    // Group expenses by date
    var groupedExpenses: [(date: String, expenses: [Expense])] {
        let grouped = Dictionary(grouping: dataStore.thisMonthExpenses) { $0.date }
        return grouped.map { (date: $0.key, expenses: $0.value) }
            .sorted { $0.date > $1.date }
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 16) {

                    // Warning bar at 80%
                    if progress >= 0.8 && progress < 1.0 {
                        HStack(spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill")
                            Text("You've used \(Int(progress * 100))% of your monthly budget!")
                                .font(.subheadline).fontWeight(.medium)
                        }
                        .foregroundColor(.orange)
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.orange.opacity(0.12))
                        .cornerRadius(12)
                        .padding(.horizontal)
                    }

                    // Monthly Budget Card
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("MONTH'S SPENDING")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundColor(.secondary)
                                Text(dataStore.currency.format(monthTotal))
                                    .font(.system(size: 32, weight: .bold, design: .rounded))
                                Text("of \(dataStore.currency.format(dataStore.monthlyBudget)) budget")
                                    .font(.subheadline).foregroundColor(.secondary)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 4) {
                                Text("REMAINING")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundColor(.secondary)
                                Text(dataStore.currency.format(remaining))
                                    .font(.system(size: 20, weight: .bold, design: .rounded))
                                    .foregroundColor(remaining >= 0 ? .primary : .red)
                            }
                        }

                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 6).fill(Color(.systemGray5)).frame(height: 8)
                                RoundedRectangle(cornerRadius: 6).fill(progressColor)
                                    .frame(width: geo.size.width * progress, height: 8)
                                    .animation(.easeInOut(duration: 0.5), value: progress)
                            }
                        }
                        .frame(height: 8)

                        HStack(spacing: 4) {
                            Circle().fill(progressColor).frame(width: 7, height: 7)
                            Text(remaining >= 0
                                 ? "\(dataStore.currency.format(remaining)) remaining this month"
                                 : "\(dataStore.currency.format(abs(remaining))) over budget")
                                .font(.caption).foregroundColor(progressColor)
                        }
                    }
                    .padding()
                    .background(Color(.systemBackground))
                    .cornerRadius(16)
                    .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
                    .padding(.horizontal)

                    // Monthly Stats Grid
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        MonthStatCard(title: "Daily Average", value: dataStore.currency.format(avgPerDay), icon: "calendar.circle.fill", color: .purple)
                        MonthStatCard(title: "Transactions", value: "\(dataStore.thisMonthExpenses.count)", icon: "list.bullet.rectangle", color: .blue)
                        MonthStatCard(title: "Best Day", value: bestDay, icon: "hand.thumbsup.fill", color: .green)
                        MonthStatCard(title: "Worst Day", value: worstDay, icon: "exclamationmark.circle.fill", color: .red)
                    }
                    .padding(.horizontal)

                    // Day by Day Bar Chart
                    VStack(alignment: .leading, spacing: 10) {
                        Text("DAY BY DAY")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(.secondary)
                            .padding(.horizontal)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(alignment: .bottom, spacing: 6) {
                                let maxAmt = dataStore.monthlyDayTotals.map { $0.amount }.max() ?? 1
                                ForEach(dataStore.monthlyDayTotals, id: \.day) { item in
                                    VStack(spacing: 4) {
                                        if item.amount > 0 {
                                            Text(formatShort(item.amount))
                                                .font(.system(size: 7))
                                                .foregroundColor(.secondary)
                                        }
                                        RoundedRectangle(cornerRadius: 4)
                                            .fill(item.date == Expense.todayString() ? Color.orange : Color.indigo)
                                            .frame(width: 20, height: max(6, 80 * CGFloat(item.amount / maxAmt)))
                                            .opacity(item.amount > 0 ? 1 : 0.2)
                                        Text("\(item.day)")
                                            .font(.system(size: 9))
                                            .foregroundColor(.secondary)
                                    }
                                }
                            }
                            .padding(.horizontal)
                            .padding(.vertical, 8)
                        }
                        .background(Color(.systemBackground))
                        .cornerRadius(16)
                        .shadow(color: .black.opacity(0.05), radius: 6, x: 0, y: 2)
                        .padding(.horizontal)
                    }

                    // All expenses grouped by day
                    VStack(alignment: .leading, spacing: 8) {
                        Text("ALL EXPENSES THIS MONTH")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(.secondary)
                            .padding(.horizontal)

                        if groupedExpenses.isEmpty {
                            VStack(spacing: 10) {
                                Image(systemName: "calendar.badge.minus")
                                    .font(.system(size: 40)).foregroundColor(.secondary)
                                Text("No expenses this month")
                                    .foregroundColor(.secondary)
                            }
                            .frame(maxWidth: .infinity).padding(.vertical, 40)
                            .background(Color(.systemBackground)).cornerRadius(16)
                            .padding(.horizontal)
                        } else {
                            ForEach(groupedExpenses, id: \.date) { group in
                                VStack(spacing: 0) {
                                    // Day header
                                    HStack {
                                        Text(formatGroupDate(group.date))
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundColor(.secondary)
                                        Spacer()
                                        Text(dataStore.currency.format(group.expenses.reduce(0) { $0 + $1.amount }))
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundColor(.secondary)
                                    }
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 8)
                                    .background(Color(.systemGray6))

                                    ForEach(Array(group.expenses.enumerated()), id: \.element.id) { index, expense in
                                        ExpenseRowView(expense: expense, currency: dataStore.currency)
                                            .swipeActions(edge: .trailing) {
                                                Button(role: .destructive) {
                                                    dataStore.deleteExpense(expense)
                                                } label: { Label("Delete", systemImage: "trash") }
                                            }
                                            .swipeActions(edge: .leading) {
                                                Button { editingExpense = expense } label: { Label("Edit", systemImage: "pencil") }
                                                    .tint(.blue)
                                            }
                                        if index < group.expenses.count - 1 {
                                            Divider().padding(.leading, 60)
                                        }
                                    }
                                }
                                .background(Color(.systemBackground))
                                .cornerRadius(16)
                                .shadow(color: .black.opacity(0.04), radius: 6, x: 0, y: 2)
                                .padding(.horizontal)
                            }
                        }
                    }
                }
                .padding(.vertical)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Monthly Summary")
            .navigationBarTitleDisplayMode(.large)
            .sheet(item: $editingExpense) { expense in
                EditExpenseView(expense: expense)
            }
        }
    }

    func formatGroupDate(_ dateStr: String) -> String {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
        guard let date = f.date(from: dateStr) else { return dateStr }
        if Calendar.current.isDateInToday(date) { return "Today" }
        if Calendar.current.isDateInYesterday(date) { return "Yesterday" }
        let f2 = DateFormatter(); f2.dateFormat = "EEEE, MMM d"
        return f2.string(from: date)
    }

    func formatShort(_ value: Double) -> String {
        let sym = dataStore.currency.symbol
        return value >= 1000 ? "\(sym)\(Int(value/1000))k" : "\(sym)\(Int(value))"
    }
}

struct MonthStatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title2).foregroundColor(color)
                .frame(width: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.system(.subheadline, design: .rounded))
                    .fontWeight(.semibold)
                    .lineLimit(1).minimumScaleFactor(0.7)
                Text(title)
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }
            Spacer()
        }
        .padding(14)
        .background(Color(.systemBackground))
        .cornerRadius(14)
        .shadow(color: .black.opacity(0.04), radius: 6, x: 0, y: 2)
    }
}
