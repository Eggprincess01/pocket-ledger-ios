import SwiftUI

struct TransactionsView: View {
    @Environment(LedgerStore.self) private var store
    @Binding var selectedMonth: Date

    @State private var showQuickEntry = false
    @State private var editingTransaction: Transaction?

    private var monthTransactions: [Transaction] {
        store.transactions(in: selectedMonth)
    }

    private var groupedDays: [(date: Date, items: [Transaction])] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: monthTransactions) { tx in
            calendar.startOfDay(for: tx.date)
        }
        return grouped
            .map { (date: $0.key, items: $0.value.sorted { $0.date > $1.date }) }
            .sorted { $0.date > $1.date }
    }

    private var budgetStatus: BudgetStatus {
        store.budgetStatus(in: selectedMonth)
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                List {
                    Section {
                        MonthSummaryCard(
                            selectedMonth: $selectedMonth,
                            income: store.totalIncome(in: selectedMonth),
                            expense: store.totalExpense(in: selectedMonth),
                            budgetStatus: budgetStatus
                        )
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                    }

                    if budgetStatus.level == .warning || budgetStatus.level == .exceeded {
                        Section {
                            BudgetAlertBanner(status: budgetStatus)
                                .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                                .listRowBackground(Color.clear)
                        }
                    }

                    if groupedDays.isEmpty {
                        Section {
                            ContentUnavailableView(
                                "本月尚無記帳紀錄",
                                systemImage: "tray",
                                description: Text("點擊右下角「+」開始快速記帳")
                            )
                            .padding(.vertical, 24)
                        }
                    } else {
                        ForEach(groupedDays, id: \.date) { group in
                            Section {
                                ForEach(group.items) { tx in
                                    TransactionRow(tx: tx)
                                        .contentShape(Rectangle())
                                        .onTapGesture {
                                            editingTransaction = tx
                                        }
                                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                            Button(role: .destructive) {
                                                store.deleteTransaction(id: tx.id)
                                            } label: {
                                                Label("刪除", systemImage: "trash")
                                            }
                                        }
                                }
                            } header: {
                                DaySectionHeader(date: group.date, items: group.items)
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)

                Button {
                    showQuickEntry = true
                } label: {
                    Image(systemName: "plus")
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                        .frame(width: 58, height: 58)
                        .background(Color.accentColor)
                        .clipShape(Circle())
                        .shadow(color: .black.opacity(0.2), radius: 8, x: 0, y: 4)
                }
                .padding(.trailing, 20)
                .padding(.bottom, 20)
                .accessibilityLabel("新增記帳")
            }
            .navigationTitle("明細")
            .sheet(isPresented: $showQuickEntry) {
                QuickEntryView()
            }
            .sheet(item: $editingTransaction) { tx in
                QuickEntryView(editingTransaction: tx)
            }
        }
    }
}

struct MonthSummaryCard: View {
    @Binding var selectedMonth: Date
    let income: Double
    let expense: Double
    let budgetStatus: BudgetStatus

    private var net: Double { income - expense }

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                Button {
                    shiftMonth(-1)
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
                    shiftMonth(1)
                } label: {
                    Image(systemName: "chevron.right.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
            }

            VStack(spacing: 4) {
                Text("本月結餘")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(Formatters.money(net))
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(net >= 0 ? Color.primary : Color.red)
            }

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("總收入")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(Formatters.money(income))
                        .font(.subheadline.bold())
                        .foregroundStyle(.green)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("總支出")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(Formatters.money(expense))
                        .font(.subheadline.bold())
                        .foregroundStyle(.red)
                }
            }

            if budgetStatus.limit > 0 {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("本月預算進度")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(Formatters.money(budgetStatus.spent)) / \(Formatters.money(budgetStatus.limit))")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    ProgressView(value: min(budgetStatus.ratio, 1.0))
                        .tint(progressTint(for: budgetStatus.level))
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.vertical, 6)
    }

    private func shiftMonth(_ delta: Int) {
        if let updated = Calendar.current.date(byAdding: .month, value: delta, to: selectedMonth) {
            selectedMonth = updated
        }
    }

    private func progressTint(for level: BudgetAlertLevel) -> Color {
        switch level {
        case .exceeded: return .red
        case .warning: return .orange
        default: return .accentColor
        }
    }
}

struct BudgetAlertBanner: View {
    let status: BudgetStatus

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: status.level == .exceeded ? "exclamationmark.triangle.fill" : "bell.badge.fill")
                .font(.title3)
                .foregroundStyle(status.level == .exceeded ? .red : .orange)
            VStack(alignment: .leading, spacing: 2) {
                Text(status.level == .exceeded ? "本月支出已超支！" : "本月支出接近預算上限")
                    .font(.subheadline.bold())
                if status.level == .exceeded {
                    Text("已超出預算 \(Formatters.money(abs(status.remaining)))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text("已使用 \(Int(status.ratio * 100))%，剩餘 \(Formatters.money(status.remaining))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
        }
        .padding(12)
        .background((status.level == .exceeded ? Color.red : Color.orange).opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct DaySectionHeader: View {
    let date: Date
    let items: [Transaction]

    private var dayExpense: Double {
        items.filter { $0.type == .expense }.reduce(0) { $0 + $1.amount }
    }

    private var dayIncome: Double {
        items.filter { $0.type == .income }.reduce(0) { $0 + $1.amount }
    }

    var body: some View {
        HStack {
            Text(Formatters.shortDate(date))
            Spacer()
            if dayIncome > 0 {
                Text("收 \(Formatters.money(dayIncome))")
                    .foregroundStyle(.green)
            }
            if dayExpense > 0 {
                Text("支 \(Formatters.money(dayExpense))")
                    .foregroundStyle(.secondary)
            }
        }
        .font(.caption)
    }
}

struct TransactionRow: View {
    @Environment(LedgerStore.self) private var store
    let tx: Transaction

    var body: some View {
        let cat = store.category(for: tx.categoryId)
        let acc = store.account(for: tx.accountId)
        let toAcc = store.account(for: tx.toAccountId)

        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(iconColor(cat: cat).opacity(0.15))
                    .frame(width: 40, height: 40)
                Image(systemName: iconName(cat: cat))
                    .foregroundStyle(iconColor(cat: cat))
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(titleText(cat: cat, acc: acc, toAcc: toAcc))
                    .font(.body.weight(.medium))
                HStack(spacing: 6) {
                    Text(acc?.name ?? "未知帳戶")
                    if !tx.note.isEmpty {
                        Text("· \(tx.note)")
                            .lineLimit(1)
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Spacer()

            Text(amountText)
                .font(.body.bold().monospacedDigit())
                .foregroundStyle(tx.type.tintColor)
        }
        .padding(.vertical, 2)
    }

    private func iconName(cat: Category?) -> String {
        if tx.type == .transfer { return "arrow.left.arrow.right" }
        return cat?.iconName ?? "questionmark.circle"
    }

    private func iconColor(cat: Category?) -> Color {
        if tx.type == .transfer { return .blue }
        if let hex = cat?.colorHex { return Color(hex: hex) }
        return .gray
    }

    private func titleText(cat: Category?, acc: Account?, toAcc: Account?) -> String {
        if tx.type == .transfer {
            return "轉帳 → \(toAcc?.name ?? "目標帳戶")"
        }
        return cat?.name ?? "未分類"
    }

    private var amountText: String {
        switch tx.type {
        case .expense: return "-\(Formatters.money(tx.amount))"
        case .income: return "+\(Formatters.money(tx.amount))"
        case .transfer: return Formatters.money(tx.amount)
        }
    }
}
