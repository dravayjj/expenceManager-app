import SwiftUI

struct DayView: View {
    @EnvironmentObject var dataStore: ExpenseDataStore
    @State private var viewDate = Date()
    @State private var editingExpense: Expense? = nil

    var viewDateString: String { Expense.string(from: viewDate) }
    var isToday: Bool { viewDateString == Expense.todayString() }

    var dayExpenses: [Expense] { dataStore.expensesFor(date: viewDateString) }
    var dayTotal: Double { dayExpenses.reduce(0) { $0 + $1.amount } }
    var dayRemaining: Double { dataStore.dailyBudget - dayTotal }
    var dayProgress: Double { min(dayTotal / max(dataStore.dailyBudget, 1), 1.0) }

    var progressColor: Color {
        if dayProgress < 0.6 { return .green }
        if dayProgress < 0.85 { return .orange }
        return .red
    }

    var topCategory: ExpenseCategory? {
        ExpenseCategory.allCases
            .map { cat in (cat, dayExpenses.filter { $0.category == cat }.reduce(0) { $0 + $1.amount }) }
            .filter { $0.1 > 0 }
            .sorted { $0.1 > $1.1 }
            .first?.0
    }

    var largestExpense: Double {
        dayExpenses.map { $0.amount }.max() ?? 0
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 16) {

                    // Day Navigator
                    HStack {
                        Button {
                            viewDate = Calendar.current.date(byAdding: .day, value: -1, to: viewDate)!
                        } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 16, weight: .semibold))
                                .frame(width: 36, height: 36)
                                .background(Color(.systemGray6))
                                .cornerRadius(10)
                        }

                        Spacer()

                        VStack(spacing: 2) {
                            HStack(spacing: 6) {
                                Text(isToday ? "Today" : dayLabel)
                                    .font(.system(size: 16, weight: .semibold))
                                if isToday {
                                    Text("TODAY")
                                        .font(.system(size: 10, weight: .bold))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(Color.indigo.opacity(0.15))
                                        .foregroundColor(.indigo)
                                        .cornerRadius(99)
                                }
                            }
                            Text(fullDayLabel)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }

                        Spacer()

                        Button {
                            guard !isToday else { return }
                            viewDate = Calendar.current.date(byAdding: .day, value: 1, to: viewDate)!
                        } label: {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 16, weight: .semibold))
                                .frame(width: 36, height: 36)
                                .background(Color(.systemGray6))
                                .cornerRadius(10)
                                .opacity(isToday ? 0.3 : 1.0)
                        }
                        .disabled(isToday)
                    }
                    .padding(.horizontal)

                    // Warning bar at 80%
                    if dayProgress >= 0.8 && dayProgress < 1.0 {
                        HStack(spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill")
                            Text("You've used \(Int(dayProgress * 100))% of your daily limit!")
                                .font(.subheadline)
                                .fontWeight(.medium)
                        }
                        .foregroundColor(.orange)
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.orange.opacity(0.12))
                        .cornerRadius(12)
                        .padding(.horizontal)
                    }

                    // Daily Budget Card
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("DAY'S SPENDING")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundColor(.secondary)
                                Text(dataStore.currency.format(dayTotal))
                                    .font(.system(size: 32, weight: .bold, design: .rounded))
                                Text("of \(dataStore.currency.format(dataStore.dailyBudget)) daily limit")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 4) {
                                HStack(spacing: 4) {
                                    if dataStore.isSyncing {
                                        ProgressView().scaleEffect(0.6)
                                    } else {
                                        Circle().fill(Color.green).frame(width: 6, height: 6)
                                    }
                                    Text("REMAINING")
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundColor(.secondary)
                                }
                                Text(dataStore.currency.format(dayRemaining))
                                    .font(.system(size: 20, weight: .bold, design: .rounded))
                                    .foregroundColor(dayRemaining >= 0 ? .primary : .red)
                            }
                        }

                        // Progress Bar
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(Color(.systemGray5))
                                    .frame(height: 8)
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(progressColor)
                                    .frame(width: geo.size.width * dayProgress, height: 8)
                                    .animation(.easeInOut(duration: 0.5), value: dayProgress)
                            }
                        }
                        .frame(height: 8)

                        HStack(spacing: 4) {
                            Circle().fill(progressColor).frame(width: 7, height: 7)
                            Text(dayRemaining >= 0
                                 ? "\(dataStore.currency.format(dayRemaining)) remaining today"
                                 : "\(dataStore.currency.format(abs(dayRemaining))) over daily limit")
                                .font(.caption)
                                .foregroundColor(progressColor)
                        }
                    }
                    .padding()
                    .background(Color(.systemBackground))
                    .cornerRadius(16)
                    .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
                    .padding(.horizontal)

                    // Quick Stats
                    HStack(spacing: 12) {
                        QuickStatCard(title: "Transactions", value: "\(dayExpenses.count)", icon: "list.bullet", color: .blue)
                        QuickStatCard(title: "Largest", value: dayExpenses.isEmpty ? "—" : dataStore.currency.format(largestExpense), icon: "arrow.up.circle", color: .orange)
                        QuickStatCard(title: "Top Category", value: topCategory?.rawValue ?? "—", icon: topCategory?.icon ?? "circle", color: topCategory?.color ?? .gray)
                    }
                    .padding(.horizontal)

                    // Expenses List
                    VStack(alignment: .leading, spacing: 8) {
                        Text("EXPENSES")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(.secondary)
                            .padding(.horizontal)

                        if dayExpenses.isEmpty {
                            VStack(spacing: 10) {
                                Image(systemName: isToday ? "tray" : "calendar.badge.minus")
                                    .font(.system(size: 40))
                                    .foregroundColor(.secondary)
                                Text(isToday ? "No expenses today" : "No expenses on this day")
                                    .foregroundColor(.secondary)
                                if isToday {
                                    Text("Tap Add to record one")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 40)
                            .background(Color(.systemBackground))
                            .cornerRadius(16)
                            .padding(.horizontal)
                        } else {
                            VStack(spacing: 0) {
                                ForEach(Array(dayExpenses.enumerated()), id: \.element.id) { index, expense in
                                    ExpenseRowView(expense: expense, currency: dataStore.currency)
                                        .swipeActions(edge: .trailing) {
                                            Button(role: .destructive) {
                                                dataStore.deleteExpense(expense)
                                            } label: {
                                                Label("Delete", systemImage: "trash")
                                            }
                                        }
                                        .swipeActions(edge: .leading) {
                                            Button {
                                                editingExpense = expense
                                            } label: {
                                                Label("Edit", systemImage: "pencil")
                                            }
                                            .tint(.blue)
                                        }
                                    if index < dayExpenses.count - 1 {
                                        Divider().padding(.leading, 60)
                                    }
                                }
                            }
                            .background(Color(.systemBackground))
                            .cornerRadius(16)
                            .shadow(color: .black.opacity(0.05), radius: 6, x: 0, y: 2)
                            .padding(.horizontal)
                        }
                    }
                }
                .padding(.vertical)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Daily View")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        viewDate = Date()
                    } label: {
                        Text("Today")
                            .font(.subheadline)
                            .foregroundColor(.indigo)
                    }
                    .opacity(isToday ? 0 : 1)
                }
            }
            .sheet(item: $editingExpense) { expense in
                EditExpenseView(expense: expense)
            }
        }
    }

    var dayLabel: String {
        let f = DateFormatter()
        f.dateFormat = "EEE, MMM d"
        return f.string(from: viewDate)
    }

    var fullDayLabel: String {
        let f = DateFormatter()
        f.dateFormat = "EEEE, MMMM d, yyyy"
        return f.string(from: viewDate)
    }
}

// MARK: - Quick Stat Card
struct QuickStatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
            Text(value)
                .font(.system(.subheadline, design: .rounded))
                .fontWeight(.semibold)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(title)
                .font(.system(size: 10))
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color(.systemBackground))
        .cornerRadius(14)
        .shadow(color: .black.opacity(0.04), radius: 6, x: 0, y: 2)
    }
}

// MARK: - Expense Row
struct ExpenseRowView: View {
    let expense: Expense
    let currency: Currency

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(expense.category.color.opacity(0.15))
                    .frame(width: 42, height: 42)
                Image(systemName: expense.category.icon)
                    .font(.system(size: 16))
                    .foregroundColor(expense.category.color)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(expense.title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Text(expense.category.rawValue + (expense.note.isEmpty ? "" : " · \(expense.note)"))
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            Text(currency.format(expense.amount))
                .font(.subheadline)
                .fontWeight(.semibold)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}
