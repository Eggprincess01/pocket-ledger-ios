import SwiftUI
import Charts

struct ReportsView: View {
    @Environment(LedgerStore.self) private var store
    @Binding var selectedMonth: Date

    @State private var chartType: TransactionType = .expense

    private var breakdown: [LedgerStore.CategoryBreakdownItem] {
        store.categoryBreakdown(in: selectedMonth, type: chartType)
    }

    private var trendItems: [LedgerStore.DailyTrendItem] {
        store.dailyTrend(in: selectedMonth)
    }

    private var totalForType: Double {
        chartType == .expense
            ? store.totalExpense(in: selectedMonth)
            : store.totalIncome(in: selectedMonth)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    monthHeader

                    Picker("統計類型", selection: $chartType) {
                        Text("支出統計").tag(TransactionType.expense)
                        Text("收入統計").tag(TransactionType.income)
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)

                    // Category Donut Chart
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("分類佔比")
                                .font(.headline)
                            Spacer()
                            Text("合計 \(Formatters.money(totalForType))")
                                .font(.subheadline.bold())
                                .foregroundStyle(chartType.tintColor)
                        }

                        if breakdown.isEmpty {
                            ContentUnavailableView(
                                "本月尚無\(chartType.title)資料",
                                systemImage: "chart.pie",
                                description: Text("新增紀錄後即可查看圓餅圖分析")
                            )
                            .frame(height: 220)
                        } else {
                            Chart(breakdown) { item in
                                SectorMark(
                                    angle: .value("金額", item.amount),
                                    innerRadius: .ratio(0.55),
                                    angularInset: 1.5
                                )
                                .cornerRadius(4)
                                .foregroundStyle(Color(hex: item.category.colorHex))
                            }
                            .frame(height: 220)

                            VStack(spacing: 10) {
                                ForEach(breakdown) { item in
                                    HStack(spacing: 10) {
                                        Circle()
                                            .fill(Color(hex: item.category.colorHex))
                                            .frame(width: 10, height: 10)
                                        Image(systemName: item.category.iconName)
                                            .foregroundStyle(Color(hex: item.category.colorHex))
                                            .frame(width: 22)
                                        Text(item.category.name)
                                            .font(.subheadline)
                                        Spacer()
                                        Text("\(Int((item.percentage * 100).rounded()))%")
                                            .font(.caption.monospacedDigit())
                                            .foregroundStyle(.secondary)
                                        Text(Formatters.money(item.amount))
                                            .font(.subheadline.bold().monospacedDigit())
                                    }
                                }
                            }
                            .padding(.top, 4)
                        }
                    }
                    .padding()
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .padding(.horizontal)

                    // Daily Trend Chart
                    VStack(alignment: .leading, spacing: 12) {
                        Text("每日收支趨勢")
                            .font(.headline)

                        if trendItems.allSatisfy({ $0.expense == 0 && $0.income == 0 }) {
                            ContentUnavailableView(
                                "本月尚無趨勢資料",
                                systemImage: "chart.bar",
                                description: Text("記帳後會顯示每日收支長條圖")
                            )
                            .frame(height: 200)
                        } else {
                            Chart {
                                ForEach(trendItems) { item in
                                    if item.expense > 0 {
                                        BarMark(
                                            x: .value("日", "\(item.day)"),
                                            y: .value("金額", item.expense)
                                        )
                                        .foregroundStyle(Color.red.opacity(0.8))
                                    }
                                    if item.income > 0 {
                                        BarMark(
                                            x: .value("日", "\(item.day)"),
                                            y: .value("金額", item.income)
                                        )
                                        .foregroundStyle(Color.green.opacity(0.8))
                                    }
                                }
                            }
                            .chartXAxis {
                                AxisMarks(values: .stride(by: 5))
                            }
                            .frame(height: 200)

                            HStack(spacing: 16) {
                                Label("支出", systemImage: "square.fill")
                                    .foregroundStyle(.red)
                                Label("收入", systemImage: "square.fill")
                                    .foregroundStyle(.green)
                            }
                            .font(.caption)
                        }
                    }
                    .padding()
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .padding(.horizontal)
                }
                .padding(.vertical)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("報表")
        }
    }

    private var monthHeader: some View {
        HStack {
            Button {
                if let d = Calendar.current.date(byAdding: .month, value: -1, to: selectedMonth) {
                    selectedMonth = d
                }
            } label: {
                Image(systemName: "chevron.left.circle.fill")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(Formatters.monthTitle(selectedMonth))
                .font(.headline)
            Spacer()
            Button {
                if let d = Calendar.current.date(byAdding: .month, value: 1, to: selectedMonth) {
                    selectedMonth = d
                }
            } label: {
                Image(systemName: "chevron.right.circle.fill")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 20)
    }
}
