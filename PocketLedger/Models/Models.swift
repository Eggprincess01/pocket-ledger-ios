import Foundation
import SwiftUI

enum TransactionType: String, Codable, CaseIterable, Identifiable {
    case expense
    case income
    case transfer

    var id: String { rawValue }

    var title: String {
        switch self {
        case .expense: return "支出"
        case .income: return "收入"
        case .transfer: return "轉帳"
        }
    }

    var tintColor: Color {
        switch self {
        case .expense: return .red
        case .income: return .green
        case .transfer: return .blue
        }
    }
}

enum AccountType: String, Codable, CaseIterable, Identifiable {
    case cash
    case bank
    case creditCard
    case mobilePay

    var id: String { rawValue }

    var title: String {
        switch self {
        case .cash: return "現金"
        case .bank: return "銀行卡"
        case .creditCard: return "信用卡"
        case .mobilePay: return "行動支付"
        }
    }

    var defaultIcon: String {
        switch self {
        case .cash: return "banknote.fill"
        case .bank: return "building.columns.fill"
        case .creditCard: return "creditcard.fill"
        case .mobilePay: return "iphone.gen3.radiowaves.left.and.right"
        }
    }

    var defaultColorHex: String {
        switch self {
        case .cash: return "#34C759"
        case .bank: return "#007AFF"
        case .creditCard: return "#FF9500"
        case .mobilePay: return "#AF52DE"
        }
    }
}

struct Account: Identifiable, Codable, Hashable {
    var id: UUID
    var name: String
    var type: AccountType
    var initialBalance: Double
    var colorHex: String
    var iconName: String

    init(
        id: UUID = UUID(),
        name: String,
        type: AccountType,
        initialBalance: Double = 0,
        colorHex: String? = nil,
        iconName: String? = nil
    ) {
        self.id = id
        self.name = name
        self.type = type
        self.initialBalance = initialBalance
        self.colorHex = colorHex ?? type.defaultColorHex
        self.iconName = iconName ?? type.defaultIcon
    }
}

struct Category: Identifiable, Codable, Hashable {
    var id: UUID
    var name: String
    var type: TransactionType
    var iconName: String
    var colorHex: String
    var monthlyBudget: Double?

    init(
        id: UUID = UUID(),
        name: String,
        type: TransactionType,
        iconName: String,
        colorHex: String,
        monthlyBudget: Double? = nil
    ) {
        self.id = id
        self.name = name
        self.type = type
        self.iconName = iconName
        self.colorHex = colorHex
        self.monthlyBudget = monthlyBudget
    }
}

struct Transaction: Identifiable, Codable, Hashable {
    var id: UUID
    var type: TransactionType
    var amount: Double
    var date: Date
    var categoryId: UUID?
    var accountId: UUID
    var toAccountId: UUID?
    var note: String

    init(
        id: UUID = UUID(),
        type: TransactionType,
        amount: Double,
        date: Date = Date(),
        categoryId: UUID? = nil,
        accountId: UUID,
        toAccountId: UUID? = nil,
        note: String = ""
    ) {
        self.id = id
        self.type = type
        self.amount = amount
        self.date = date
        self.categoryId = categoryId
        self.accountId = accountId
        self.toAccountId = toAccountId
        self.note = note
    }
}

struct LedgerBackup: Codable {
    var version: Int
    var exportedAt: Date
    var accounts: [Account]
    var categories: [Category]
    var transactions: [Transaction]
    var monthlyTotalBudget: Double
}

enum BudgetAlertLevel: Equatable {
    case unset
    case normal
    case warning   // >= 80%
    case exceeded  // > 100%
}

struct BudgetStatus {
    let spent: Double
    let limit: Double

    var ratio: Double {
        guard limit > 0 else { return 0 }
        return spent / limit
    }

    var remaining: Double {
        limit - spent
    }

    var level: BudgetAlertLevel {
        guard limit > 0 else { return .unset }
        if ratio > 1.0 { return .exceeded }
        if ratio >= 0.8 { return .warning }
        return .normal
    }
}
