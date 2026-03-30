import SwiftUI

// MARK: - Add Expense View
struct AddExpenseView: View {
    @EnvironmentObject var dataStore: ExpenseDataStore
    @State private var title = ""
    @State private var amountText = ""
    @State private var category: ExpenseCategory = .food
    @State private var date = Date()
    @State private var note = ""
    @State private var showSuccess = false
    @FocusState private var focusedField: Field?
    enum Field { case title, amount, note }

    var isValid: Bool {
        !title.isEmpty && Double(amountText) != nil && Double(amountText)! > 0
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {

                    // Big amount input
                    VStack(spacing: 6) {
                        Text("Amount (\(dataStore.currency.symbol))")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.secondary)
                        HStack(alignment: .center, spacing: 2) {
                            Text(dataStore.currency.symbol)
                                .font(.system(size: 34, weight: .light))
                                .foregroundColor(.secondary)
                            TextField("0.00", text: $amountText)
                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.center)
                                .focused($focusedField, equals: .amount)
                        }
                        .padding(.vertical, 18)
                        .frame(maxWidth: .infinity)
                        .background(Color(.systemBackground))
                        .cornerRadius(16)
                        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
                    }

                    // Details
                    VStack(spacing: 0) {
                        HStack {
                            Image(systemName: "text.cursor").foregroundColor(.secondary).frame(width: 24)
                            TextField("Expense title", text: $title).focused($focusedField, equals: .title)
                        }
                        .padding()

                        Divider().padding(.leading, 52)

                        HStack {
                            Image(systemName: "calendar").foregroundColor(.secondary).frame(width: 24)
                            DatePicker("Date", selection: $date, displayedComponents: .date)
                        }
                        .padding()

                        Divider().padding(.leading, 52)

                        HStack(alignment: .top) {
                            Image(systemName: "note.text").foregroundColor(.secondary).frame(width: 24).padding(.top, 2)
                            TextField("Add a note (optional)", text: $note, axis: .vertical)
                                .focused($focusedField, equals: .note)
                                .lineLimit(3)
                        }
                        .padding()
                    }
                    .background(Color(.systemBackground))
                    .cornerRadius(16)
                    .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)

                    // Category Grid
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Category")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.secondary)
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 10) {
                            ForEach(ExpenseCategory.allCases, id: \.self) { cat in
                                Button {
                                    category = cat
                                } label: {
                                    VStack(spacing: 4) {
                                        ZStack {
                                            Circle()
                                                .fill(cat.color.opacity(category == cat ? 1.0 : 0.15))
                                                .frame(width: 44, height: 44)
                                            Image(systemName: cat.icon)
                                                .font(.system(size: 18))
                                                .foregroundColor(category == cat ? .white : cat.color)
                                        }
                                        Text(cat.rawValue)
                                            .font(.system(size: 10))
                                            .foregroundColor(category == cat ? cat.color : .secondary)
                                            .fontWeight(category == cat ? .semibold : .regular)
                                    }
                                }
                            }
                        }
                    }
                    .padding()
                    .background(Color(.systemBackground))
                    .cornerRadius(16)
                    .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)

                    // Add Button
                    Button {
                        addExpense()
                    } label: {
                        HStack {
                            Image(systemName: showSuccess ? "checkmark" : "plus")
                            Text(showSuccess ? "Added!" : "Add Expense")
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(isValid ? Color.indigo : Color(.systemGray4))
                        .foregroundColor(.white)
                        .cornerRadius(14)
                    }
                    .disabled(!isValid)
                }
                .padding()
                .padding(.bottom, 30)
            }
            .navigationTitle("Add Expense")
            .background(Color(.systemGroupedBackground))
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { focusedField = nil }
                }
            }
        }
    }

    func addExpense() {
        guard let amount = Double(amountText), amount > 0 else { return }
        let dateStr = Expense.string(from: date)
        dataStore.addExpense(title: title, amount: amount, category: category, date: dateStr, note: note)
        withAnimation { showSuccess = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            title = ""; amountText = ""; category = .food; date = Date(); note = ""
            withAnimation { showSuccess = false }
        }
    }
}

// MARK: - Edit Expense View
struct EditExpenseView: View {
    @EnvironmentObject var dataStore: ExpenseDataStore
    @Environment(\.dismiss) var dismiss
    let expense: Expense

    @State private var title: String
    @State private var amountText: String
    @State private var category: ExpenseCategory
    @State private var date: Date
    @State private var note: String

    init(expense: Expense) {
        self.expense = expense
        _title = State(initialValue: expense.title)
        _amountText = State(initialValue: String(format: "%.2f", expense.amount))
        _category = State(initialValue: expense.category)
        _date = State(initialValue: expense.dateValue)
        _note = State(initialValue: expense.note)
    }

    var isValid: Bool {
        !title.isEmpty && Double(amountText) != nil && Double(amountText)! > 0
    }

    var body: some View {
        NavigationView {
            Form {
                Section("Amount") {
                    HStack {
                        Text(dataStore.currency.symbol).foregroundColor(.secondary)
                        TextField("0.00", text: $amountText).keyboardType(.decimalPad)
                    }
                }
                Section("Details") {
                    TextField("Title", text: $title)
                    Picker("Category", selection: $category) {
                        ForEach(ExpenseCategory.allCases, id: \.self) { cat in
                            Label(cat.rawValue, systemImage: cat.icon).tag(cat)
                        }
                    }
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                    TextField("Note (optional)", text: $note, axis: .vertical).lineLimit(3)
                }
            }
            .navigationTitle("Edit Expense")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") { save() }
                        .fontWeight(.semibold).disabled(!isValid)
                }
            }
        }
    }

    func save() {
        guard let amount = Double(amountText) else { return }
        var updated = expense
        updated.title = title
        updated.amount = amount
        updated.category = category
        updated.date = Expense.string(from: date)
        updated.note = note
        dataStore.updateExpense(updated)
        dismiss()
    }
}
