import SwiftUI

struct StatisticsView: View {
    @EnvironmentObject var dataStore: ExpenseDataStore

    var total: Double { dataStore.thisMonthTotal }
    var avgPerDay: Double {
        let day = Calendar.current.component(.day, from: Date())
        return day > 0 ? total / Double(day) : 0
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 16) {

                    if dataStore.spendingByCategory.isEmpty {
                        VStack(spacing: 16) {
                            Image(systemName: "chart.pie")
                                .font(.system(size: 60)).foregroundColor(.secondary)
                            Text("No data yet")
                                .font(.title2).fontWeight(.semibold)
                            Text("Add some expenses to see your statistics")
                                .foregroundColor(.secondary).multilineTextAlignment(.center)
                        }
                        .padding(.top, 60)
                    } else {
                        // Pie Chart
                        PieChartCard()

                        // Summary
                        VStack(spacing: 0) {
                            ForEach([
                                ("Total Spent", dataStore.currency.format(total), Color.red),
                                ("Monthly Budget", dataStore.currency.format(dataStore.monthlyBudget), Color.indigo),
                                ("Remaining", dataStore.currency.format(dataStore.monthlyBudget - total), dataStore.monthlyBudget - total >= 0 ? Color.green : Color.red),
                                ("Daily Budget", dataStore.currency.format(dataStore.dailyBudget), Color.orange),
                                ("Daily Average", dataStore.currency.format(avgPerDay), Color.purple),
                                ("Transactions", "\(dataStore.thisMonthExpenses.count)", Color.teal),
                            ], id: \.0) { label, value, color in
                                HStack {
                                    Text(label).font(.subheadline).foregroundColor(.secondary)
                                    Spacer()
                                    Text(value).font(.subheadline).fontWeight(.semibold).foregroundColor(color)
                                }
                                .padding(.horizontal)
                                .padding(.vertical, 12)
                                Divider().padding(.horizontal)
                            }
                        }
                        .background(Color(.systemBackground))
                        .cornerRadius(16)
                        .shadow(color: .black.opacity(0.05), radius: 6, x: 0, y: 2)
                        .padding(.horizontal)

                        // Category breakdown
                        CategoryBreakdownCard()
                    }
                }
                .padding(.vertical)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Statistics")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}

// MARK: - Pie Chart
struct PieChartCard: View {
    @EnvironmentObject var dataStore: ExpenseDataStore
    @State private var selectedIndex: Int? = nil

    var total: Double { dataStore.spendingByCategory.reduce(0) { $0 + $1.total } }

    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 24) {
                ZStack {
                    ForEach(Array(slices.enumerated()), id: \.offset) { index, slice in
                        PieSlice(startAngle: slice.start, endAngle: slice.end)
                            .fill(dataStore.spendingByCategory[index].category.color)
                            .scaleEffect(selectedIndex == index ? 1.06 : 1.0)
                            .animation(.spring(response: 0.3), value: selectedIndex)
                            .onTapGesture { selectedIndex = selectedIndex == index ? nil : index }
                    }
                    VStack(spacing: 4) {
                        if let sel = selectedIndex {
                            let item = dataStore.spendingByCategory[sel]
                            Image(systemName: item.category.icon).font(.title2).foregroundColor(item.category.color)
                            Text(dataStore.currency.format(item.total)).font(.system(.subheadline, design: .rounded)).fontWeight(.bold)
                            Text(item.category.rawValue).font(.caption).foregroundColor(.secondary)
                        } else {
                            Text("Total").font(.caption).foregroundColor(.secondary)
                            Text(dataStore.currency.format(total)).font(.system(.subheadline, design: .rounded)).fontWeight(.bold)
                        }
                    }
                }
                .frame(width: 180, height: 180)

                // Legend
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(Array(dataStore.spendingByCategory.enumerated()), id: \.element.category) { index, item in
                        HStack(spacing: 8) {
                            Circle().fill(item.category.color).frame(width: 8, height: 8)
                            Text(item.category.rawValue).font(.caption).foregroundColor(.secondary)
                            Spacer()
                            Text(dataStore.currency.format(item.total)).font(.caption).fontWeight(.medium)
                        }
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
        .padding(.horizontal)
    }

    struct Slice { let start: Angle; let end: Angle }
    var slices: [Slice] {
        var start = Angle(degrees: -90)
        return dataStore.spendingByCategory.map { item in
            let fraction = item.total / total
            let end = start + Angle(degrees: fraction * 360)
            let slice = Slice(start: start, end: end)
            start = end
            return slice
        }
    }
}

struct PieSlice: Shape {
    let startAngle: Angle
    let endAngle: Angle
    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        let inner = radius * 0.5
        var path = Path()
        path.move(to: CGPoint(x: center.x + inner * cos(CGFloat(startAngle.radians)), y: center.y + inner * sin(CGFloat(startAngle.radians))))
        path.addArc(center: center, radius: inner, startAngle: startAngle, endAngle: endAngle, clockwise: false)
        path.addArc(center: center, radius: radius, startAngle: endAngle, endAngle: startAngle, clockwise: true)
        path.closeSubpath()
        return path
    }
}

// MARK: - Category Breakdown
struct CategoryBreakdownCard: View {
    @EnvironmentObject var dataStore: ExpenseDataStore
    var total: Double { dataStore.spendingByCategory.reduce(0) { $0 + $1.total } }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Category Breakdown")
                .font(.headline).padding(.horizontal)

            VStack(spacing: 0) {
                ForEach(Array(dataStore.spendingByCategory.enumerated()), id: \.element.category) { index, item in
                    VStack(spacing: 8) {
                        HStack {
                            ZStack {
                                Circle().fill(item.category.color.opacity(0.15)).frame(width: 36, height: 36)
                                Image(systemName: item.category.icon).foregroundColor(item.category.color).font(.system(size: 14))
                            }
                            Text(item.category.rawValue).font(.subheadline)
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(dataStore.currency.format(item.total)).font(.subheadline).fontWeight(.semibold)
                                Text("\(Int((item.total / total) * 100))%").font(.caption).foregroundColor(.secondary)
                            }
                        }
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 4).fill(Color(.systemGray5)).frame(height: 6)
                                RoundedRectangle(cornerRadius: 4).fill(item.category.color)
                                    .frame(width: geo.size.width * CGFloat(item.total / total), height: 6)
                            }
                        }
                        .frame(height: 6)
                    }
                    .padding()
                    if index < dataStore.spendingByCategory.count - 1 {
                        Divider().padding(.horizontal)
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
