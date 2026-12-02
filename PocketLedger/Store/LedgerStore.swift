import Foundation
import Observation

@Observable
final class LedgerStore {
    var accounts: [Account] = []
    var categories: [Category] = []
    var transactions: [Transaction] = []
    var monthlyTotalBudget: Double = 20000

    private let storageURL: URL
    private let calendar = Calendar.current

    static var defaultStorageURL: URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return dir.appendingPathComponent("ledger_data.json")
    }

    init(storageURL: URL = LedgerStore.defaultStorageURL) {
        self.storageURL = storageURL
        load()
    }

    // MARK: - Persistence

    func load() {
        guard FileManager.default.fileExists(atPath: storageURL.path) else {
            seedDefaults()
            save()
            return
        }
        do {
            let data = try Data(contentsOf: storageURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let backup = try decoder.decode(LedgerBackup.self, from: data)
            self.accounts = backup.accounts
            self.categories = backup.categories
            self.transactions = backup.transactions
            self.monthlyTotalBudget = backup.monthlyTotalBudget
            if accounts.isEmpty || categories.isEmpty {
                seedDefaultsIfMissing()
                save()
            }
        } catch {
            seedDefaults()
            save()
        }
    }

    func save() {
        do {
            let data = try exportJSON()
            try data.write(to: storageURL, options: [.atomic])
        } catch {
            print("Failed to save ledger data: \(error)")
        }
    }

    func exportJSON() throws -> Data {
        let backup = LedgerBackup(
            version: 1,
            exportedAt: Date(),
            accounts: accounts,
            categories: categories,
            transactions: transactions,
            monthlyTotalBudget: monthlyTotalBudget
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(backup)
    }

    func importJSON(_ data: Data) throws {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let backup = try decoder.decode(LedgerBackup.self, from: data)
        self.accounts = backup.accounts
        self.categories = backup.categories
        self.transactions = backup.transactions
        self.monthlyTotalBudget = backup.monthlyTotalBudget
        save()
    }

    func exportCSV() -> String {
        var lines = ["日期,類型,分類,帳戶,轉入帳戶,金額,備註"]
        let iso = ISO8601DateFormatter()
        let sorted = transactions.sorted { $0.date > $1.date }
        for tx in sorted {
            let dateStr = iso.string(from: tx.date)
            let typeStr = tx.type.title
            let catName = category(for: tx.categoryId)?.name ?? (tx.type == .transfer ? "帳戶轉帳" : "未分類")
            let accName = account(for: tx.accountId)?.name ?? "未知帳戶"
            let toAccName = tx.toAccountId.flatMap { account(for: $0)?.name } ?? ""
            let safeNote = tx.note.replacingOccurrences(of: "\"", with: "\"\"")
            lines.append("\"\(dateStr)\",\"\(typeStr)\",\"\(catName)\",\"\(accName)\",\"\(toAccName)\",\(Int(tx.amount)),\"\(safeNote)\"")
        }
        return lines.joined(separator: "\n")
    }

    // MARK: - Seed Defaults

    private func seedDefaults() {
        accounts = [
            Account(name: "現金錢包", type: .cash, initialBalance: 3000),
            Account(name: "薪轉銀行卡", type: .bank, initialBalance: 35000),
            Account(name: "主力信用卡", type: .creditCard, initialBalance: 0),
            Account(name: "行動支付", type: .mobilePay, initialBalance: 2000)
        ]

        categories = [
            Category(name: "餐飲", type: .expense, iconName: "fork.knife", colorHex: "#FF6B6B", monthlyBudget: 8000),
            Category(name: "交通", type: .expense, iconName: "tram.fill", colorHex: "#4ECDC4", monthlyBudget: 2500),
            Category(name: "購物", type: .expense, iconName: "bag.fill", colorHex: "#FF9F1C", monthlyBudget: 4000),
            Category(name: "娛樂", type: .expense, iconName: "gamecontroller.fill", colorHex: "#A55EEA"),
            Category(name: "居家", type: .expense, iconName: "house.fill", colorHex: "#45B7D1"),
            Category(name: "醫療", type: .expense, iconName: "cross.case.fill", colorHex: "#EB3B5A"),
            Category(name: "教育", type: .expense, iconName: "book.fill", colorHex: "#3867D6"),
            Category(name: "其他支出", type: .expense, iconName: "ellipsis.circle.fill", colorHex: "#778CA3"),

            Category(name: "薪資", type: .income, iconName: "briefcase.fill", colorHex: "#20BF6B"),
            Category(name: "獎金", type: .income, iconName: "gift.fill", colorHex: "#0FB9B1"),
            Category(name: "投資", type: .income, iconName: "chart.line.uptrend.xyaxis", colorHex: "#2D98DA"),
            Category(name: "其他收入", type: .income, iconName: "plus.circle.fill", colorHex: "#8854D0")
        ]
        transactions = []
        monthlyTotalBudget = 20000
    }

    private func seedDefaultsIfMissing() {
        if accounts.isEmpty {
            accounts = [Account(name: "現金錢包", type: .cash, initialBalance: 0)]
        }
        if categories.isEmpty {
            categories = [
                Category(name: "餐飲", type: .expense, iconName: "fork.knife", colorHex: "#FF6B6B"),
                Category(name: "薪資", type: .income, iconName: "briefcase.fill", colorHex: "#20BF6B")
            ]
        }
    }

    // MARK: - CRUD

    func addTransaction(_ tx: Transaction) {
        transactions.append(tx)
        save()
    }

    func updateTransaction(_ tx: Transaction) {
        if let idx = transactions.firstIndex(where: { $0.id == tx.id }) {
            transactions[idx] = tx
            save()
        }
    }

    func deleteTransaction(id: UUID) {
        transactions.removeAll { $0.id == id }
        save()
    }

    func addAccount(_ account: Account) {
        accounts.append(account)
        save()
    }

    func updateAccount(_ account: Account) {
        if let idx = accounts.firstIndex(where: { $0.id == account.id }) {
            accounts[idx] = account
            save()
        }
    }

    func deleteAccount(id: UUID) {
        accounts.removeAll { $0.id == id }
        save()
    }

    func addCategory(_ category: Category) {
        categories.append(category)
        save()
    }

    func updateCategory(_ category: Category) {
        if let idx = categories.firstIndex(where: { $0.id == category.id }) {
            categories[idx] = category
            save()
        }
    }

    func deleteCategory(id: UUID) {
        categories.removeAll { $0.id == id }
        save()
    }

    func updateMonthlyBudget(_ amount: Double) {
        monthlyTotalBudget = max(0, amount)
        save()
    }

    // MARK: - Lookup Helpers

    func account(for id: UUID?) -> Account? {
        guard let id else { return nil }
        return accounts.first { $0.id == id }
    }

    func category(for id: UUID?) -> Category? {
        guard let id else { return nil }
        return categories.first { $0.id == id }
    }

    func categories(for type: TransactionType) -> [Category] {
        categories.filter { $0.type == type }
    }

    // MARK: - Calculations

    func balance(for account: Account) -> Double {
        var total = account.initialBalance
        for tx in transactions {
            switch tx.type {
            case .expense:
                if tx.accountId == account.id {
                    total -= tx.amount
                }
            case .income:
                if tx.accountId == account.id {
                    total += tx.amount
                }
            case .transfer:
                if tx.accountId == account.id {
                    total -= tx.amount
                }
                if tx.toAccountId == account.id {
                    total += tx.amount
                }
            }
        }
        return total
    }

    var totalNetWorth: Double {
        accounts.reduce(0) { $0 + balance(for: $1) }
    }

    func transactions(in month: Date) -> [Transaction] {
        transactions
            .filter { calendar.isDate($0.date, equalTo: month, toGranularity: .month) }
            .sorted { $0.date > $1.date }
    }

    func totalExpense(in month: Date) -> Double {
        transactions(in: month)
            .filter { $0.type == .expense }
            .reduce(0) { $0 + $1.amount }
    }

    func totalIncome(in month: Date) -> Double {
        transactions(in: month)
            .filter { $0.type == .income }
            .reduce(0) { $0 + $1.amount }
    }

    func netBalance(in month: Date) -> Double {
        totalIncome(in: month) - totalExpense(in: month)
    }

    func budgetStatus(in month: Date) -> BudgetStatus {
        BudgetStatus(spent: totalExpense(in: month), limit: monthlyTotalBudget)
    }

    func categoryBudgetStatus(for category: Category, in month: Date) -> BudgetStatus? {
        guard let limit = category.monthlyBudget, limit > 0 else { return nil }
        let spent = transactions(in: month)
            .filter { $0.type == .expense && $0.categoryId == category.id }
            .reduce(0) { $0 + $1.amount }
        return BudgetStatus(spent: spent, limit: limit)
    }

    struct CategoryBreakdownItem: Identifiable {
        let id: UUID
        let category: Category
        let amount: Double
        let percentage: Double
    }

    func categoryBreakdown(in month: Date, type: TransactionType) -> [CategoryBreakdownItem] {
        let monthTxs = transactions(in: month).filter { $0.type == type }
        let total = monthTxs.reduce(0) { $0 + $1.amount }
        guard total > 0 else { return [] }

        var sums: [UUID: Double] = [:]
        for tx in monthTxs {
            if let cid = tx.categoryId {
                sums[cid, default: 0] += tx.amount
            }
        }

        return sums.compactMap { cid, amount in
            guard let cat = category(for: cid) else { return nil }
            return CategoryBreakdownItem(
                id: cid,
                category: cat,
                amount: amount,
                percentage: amount / total
            )
        }
        .sorted { $0.amount > $1.amount }
    }

    struct DailyTrendItem: Identifiable {
        let id: Int
        let day: Int
        let expense: Double
        let income: Double
    }

    func dailyTrend(in month: Date) -> [DailyTrendItem] {
        guard let range = calendar.range(of: .day, in: .month, for: month) else { return [] }
        let monthTxs = transactions(in: month)

        var expenseByDay: [Int: Double] = [:]
        var incomeByDay: [Int: Double] = [:]

        for tx in monthTxs {
            let day = calendar.component(.day, from: tx.date)
            if tx.type == .expense {
                expenseByDay[day, default: 0] += tx.amount
            } else if tx.type == .income {
                incomeByDay[day, default: 0] += tx.amount
            }
        }

        return range.map { day in
            DailyTrendItem(
                id: day,
                day: day,
                expense: expenseByDay[day, default: 0],
                income: incomeByDay[day, default: 0]
            )
        }
    }
}
