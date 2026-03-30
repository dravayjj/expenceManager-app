import SwiftUI
import FirebaseFirestore
import Combine

// MARK: - Currency
enum Currency: String, CaseIterable, Codable {
    case INR, USD, EUR, GBP, JPY, AUD, CAD, SGD, AED, CHF

    var symbol: String {
        switch self {
        case .INR: return "₹"
        case .USD: return "$"
        case .EUR: return "€"
        case .GBP: return "£"
        case .JPY: return "¥"
        case .AUD: return "A$"
        case .CAD: return "C$"
        case .SGD: return "S$"
        case .AED: return "د.إ"
        case .CHF: return "Fr"
        }
    }

    var flag: String {
        switch self {
        case .INR: return "🇮🇳"
        case .USD: return "🇺🇸"
        case .EUR: return "🇪🇺"
        case .GBP: return "🇬🇧"
        case .JPY: return "🇯🇵"
        case .AUD: return "🇦🇺"
        case .CAD: return "🇨🇦"
        case .SGD: return "🇸🇬"
        case .AED: return "🇦🇪"
        case .CHF: return "🇨🇭"
        }
    }

    var name: String {
        switch self {
        case .INR: return "Indian Rupee"
        case .USD: return "US Dollar"
        case .EUR: return "Euro"
        case .GBP: return "British Pound"
        case .JPY: return "Japanese Yen"
        case .AUD: return "Australian Dollar"
        case .CAD: return "Canadian Dollar"
        case .SGD: return "Singapore Dollar"
        case .AED: return "UAE Dirham"
        case .CHF: return "Swiss Franc"
        }
    }

    func format(_ value: Double) -> String {
        switch self {
        case .JPY:
            return "\(symbol)\(Int(value).formatted())"
        case .INR:
            let formatter = NumberFormatter()
            formatter.numberStyle = .decimal
            formatter.maximumFractionDigits = 2
            formatter.locale = Locale(identifier: "en_IN")
            return "\(symbol)\(formatter.string(from: NSNumber(value: value)) ?? "\(value)")"
        default:
            return String(format: "\(symbol)%.2f", value)
        }
    }
}

// MARK: - Expense Category
enum ExpenseCategory: String, CaseIterable, Codable {
    case food = "Food"
    case transport = "Transport"
    case shopping = "Shopping"
    case health = "Health"
    case entertainment = "Entertainment"
    case bills = "Bills"
    case other = "Other"

    var icon: String {
        switch self {
        case .food: return "fork.knife"
        case .transport: return "car.fill"
        case .shopping: return "bag.fill"
        case .health: return "heart.fill"
        case .entertainment: return "tv.fill"
        case .bills: return "doc.text.fill"
        case .other: return "ellipsis.circle.fill"
        }
    }

    var color: Color {
        switch self {
        case .food: return .orange
        case .transport: return .blue
        case .shopping: return .pink
        case .health: return .red
        case .entertainment: return .purple
        case .bills: return .teal
        case .other: return .gray
        }
    }
}

// MARK: - Expense Model
struct Expense: Identifiable, Codable {
    var id: String
    var title: String
    var amount: Double
    var category: ExpenseCategory
    var date: String
    var note: String
    var createdAt: String

    var dateValue: Date {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.date(from: date) ?? Date()
    }

    static func todayString() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    static func string(from date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }
}

// MARK: - Data Store
final class ExpenseDataStore: ObservableObject {
    @Published var expenses: [Expense] = []
    @Published var monthlyBudget: Double = 10000
    @Published var dailyBudget: Double = 500
    @Published var currency: Currency = .INR
    @Published var isSyncing = false
    @Published var showDailyAlert = false
    @Published var showMonthlyAlert = false
    @Published var alertOverAmount: Double = 0

    private var db = Firestore.firestore()
    private var listener: ListenerRegistration?
    private var userId: String?
    private var dailyAlertShown = false
    private var monthlyAlertShown = false

    // MARK: - Listen
    func startListening(userId: String) {
        self.userId = userId
        loadSettings(userId: userId)

        listener = db.collection("users").document(userId)
            .collection("expenses")
            .order(by: "createdAt", descending: true)
            .addSnapshotListener { [weak self] snapshot, _ in
                guard let self = self, let docs = snapshot?.documents else { return }
                DispatchQueue.main.async {
                    self.expenses = docs.compactMap { doc -> Expense? in
                        let d = doc.data()
                        guard let title = d["title"] as? String,
                              let amount = d["amount"] as? Double,
                              let categoryRaw = d["category"] as? String,
                              let date = d["date"] as? String else { return nil }
                        return Expense(
                            id: doc.documentID,
                            title: title,
                            amount: amount,
                            category: ExpenseCategory(rawValue: categoryRaw) ?? .other,
                            date: date,
                            note: d["note"] as? String ?? "",
                            createdAt: d["createdAt"] as? String ?? ""
                        )
                    }
                    self.isSyncing = false
                    self.checkBudgetAlerts()
                }
            }
    }

    func stopListening() {
        listener?.remove()
        listener = nil
        expenses = []
    }

    // MARK: - Settings
    private func loadSettings(userId: String) {
        db.collection("users").document(userId).getDocument { [weak self] snap, _ in
            guard let self = self, let data = snap?.data() else { return }
            DispatchQueue.main.async {
                if let b = data["monthlyBudget"] as? Double { self.monthlyBudget = b }
                if let d = data["dailyBudget"] as? Double { self.dailyBudget = d }
                if let c = data["currency"] as? String, let cur = Currency(rawValue: c) { self.currency = cur }
            }
        }
    }

    func saveSettings() {
        guard let userId = userId else { return }
        db.collection("users").document(userId).setData([
            "monthlyBudget": monthlyBudget,
            "dailyBudget": dailyBudget,
            "currency": currency.rawValue
        ], merge: true)
    }

    // MARK: - CRUD
    func addExpense(title: String, amount: Double, category: ExpenseCategory, date: String, note: String) {
        guard let userId = userId else { return }
        isSyncing = true
        let data: [String: Any] = [
            "title": title,
            "amount": amount,
            "category": category.rawValue,
            "date": date,
            "note": note,
            "createdAt": ISO8601DateFormatter().string(from: Date())
        ]
        db.collection("users").document(userId).collection("expenses").addDocument(data: data)
    }

    func updateExpense(_ expense: Expense) {
        guard let userId = userId else { return }
        isSyncing = true
        db.collection("users").document(userId).collection("expenses").document(expense.id).setData([
            "title": expense.title,
            "amount": expense.amount,
            "category": expense.category.rawValue,
            "date": expense.date,
            "note": expense.note,
            "createdAt": expense.createdAt
        ])
    }

    func deleteExpense(_ expense: Expense) {
        guard let userId = userId else { return }
        isSyncing = true
        db.collection("users").document(userId).collection("expenses").document(expense.id).delete()
    }

    func deleteAll() {
        guard let userId = userId else { return }
        expenses.forEach { expense in
            db.collection("users").document(userId).collection("expenses").document(expense.id).delete()
        }
    }

    // MARK: - Computed
    func expensesFor(date: String) -> [Expense] {
        expenses.filter { $0.date == date }
    }

    func totalFor(date: String) -> Double {
        expensesFor(date: date).reduce(0) { $0 + $1.amount }
    }

    var thisMonthExpenses: [Expense] {
        let cal = Calendar.current
        let now = Date()
        return expenses.filter { cal.isDate($0.dateValue, equalTo: now, toGranularity: .month) }
    }

    var thisMonthTotal: Double {
        thisMonthExpenses.reduce(0) { $0 + $1.amount }
    }

    var spendingByCategory: [(category: ExpenseCategory, total: Double)] {
        ExpenseCategory.allCases.compactMap { cat in
            let total = thisMonthExpenses.filter { $0.category == cat }.reduce(0) { $0 + $1.amount }
            return total > 0 ? (cat, total) : nil
        }.sorted { $0.total > $1.total }
    }

    // Day by day totals for current month
    var monthlyDayTotals: [(day: Int, date: String, amount: Double)] {
        let now = Date()
        let cal = Calendar.current
        let day = cal.component(.day, from: now)
        let year = cal.component(.year, from: now)
        let month = cal.component(.month, from: now)
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return (1...day).map { d in
            let date = f.string(from: cal.date(from: DateComponents(year: year, month: month, day: d))!)
            return (d, date, totalFor(date: date))
        }
    }

    // MARK: - Budget Alerts
    func checkBudgetAlerts() {
        let today = Expense.todayString()
        let dayTotal = totalFor(date: today)
        let monthTotal = thisMonthTotal

        if dayTotal > dailyBudget && !dailyAlertShown {
            dailyAlertShown = true
            alertOverAmount = dayTotal - dailyBudget
            showDailyAlert = true
        }

        if monthTotal > monthlyBudget && !monthlyAlertShown {
            monthlyAlertShown = true
            alertOverAmount = monthTotal - monthlyBudget
            showMonthlyAlert = true
        }
    }

    func resetDailyAlert() {
        dailyAlertShown = false
        showDailyAlert = false
    }
}
