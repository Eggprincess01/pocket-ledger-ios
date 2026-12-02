import XCTest
@testable import PocketLedger

final class LedgerStoreTests: XCTestCase {
    private var tempURL: URL!

    override func setUp() {
        super.setUp()
        tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("ledger_test_\(UUID().uuidString).json")
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: tempURL)
        super.tearDown()
    }

    func testAccountBalanceWithExpenseIncomeAndTransfer() {
        let store = LedgerStore(storageURL: tempURL)
        guard let cash = store.accounts.first(where: { $0.type == .cash }),
              let bank = store.accounts.first(where: { $0.type == .bank }),
              let food = store.categories.first(where: { $0.type == .expense }),
              let salary = store.categories.first(where: { $0.type == .income }) else {
            XCTFail("Missing default seeded accounts or categories")
            return
        }

        let initialCash = store.balance(for: cash)
        let initialBank = store.balance(for: bank)

        store.addTransaction(Transaction(type: .expense, amount: 150, categoryId: food.id, accountId: cash.id, note: "午餐"))
        store.addTransaction(Transaction(type: .income, amount: 5000, categoryId: salary.id, accountId: bank.id, note: "獎金"))
        store.addTransaction(Transaction(type: .transfer, amount: 1000, accountId: bank.id, toAccountId: cash.id, note: "提款"))

        XCTAssertEqual(store.balance(for: cash), initialCash - 150 + 1000, accuracy: 0.001)
        XCTAssertEqual(store.balance(for: bank), initialBank + 5000 - 1000, accuracy: 0.001)
    }

    func testBudgetAlertLevels() {
        let store = LedgerStore(storageURL: tempURL)
        guard let cash = store.accounts.first,
              let food = store.categories.first(where: { $0.type == .expense }) else {
            XCTFail("Missing defaults")
            return
        }

        store.updateMonthlyBudget(1000)
        let now = Date()

        store.addTransaction(Transaction(type: .expense, amount: 500, date: now, categoryId: food.id, accountId: cash.id))
        XCTAssertEqual(store.budgetStatus(in: now).level, .normal)

        store.addTransaction(Transaction(type: .expense, amount: 300, date: now, categoryId: food.id, accountId: cash.id))
        XCTAssertEqual(store.budgetStatus(in: now).level, .warning)

        store.addTransaction(Transaction(type: .expense, amount: 250, date: now, categoryId: food.id, accountId: cash.id))
        XCTAssertEqual(store.budgetStatus(in: now).level, .exceeded)
    }

    func testJSONExportAndImportRoundTrip() throws {
        let store = LedgerStore(storageURL: tempURL)
        guard let cash = store.accounts.first,
              let food = store.categories.first(where: { $0.type == .expense }) else {
            XCTFail("Missing defaults")
            return
        }

        store.addTransaction(Transaction(type: .expense, amount: 280, categoryId: food.id, accountId: cash.id, note: "咖啡"))
        let exported = try store.exportJSON()

        let restoredURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("ledger_restored_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: restoredURL) }

        let restoredStore = LedgerStore(storageURL: restoredURL)
        try restoredStore.importJSON(exported)

        XCTAssertEqual(restoredStore.transactions.count, 1)
        XCTAssertEqual(restoredStore.transactions.first?.note, "咖啡")
        XCTAssertEqual(restoredStore.transactions.first?.amount, 280)
    }
}
