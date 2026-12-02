import SwiftUI

struct AccountsView: View {
    @Environment(LedgerStore.self) private var store
    @State private var showAddAccount = false
    @State private var editingAccount: Account?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: 6) {
                        Text("總淨資產")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(Formatters.money(store.totalNetWorth))
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundStyle(store.totalNetWorth >= 0 ? Color.primary : Color.red)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                }

                Section("我的帳戶") {
                    ForEach(store.accounts) { account in
                        let currentBalance = store.balance(for: account)
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(Color(hex: account.colorHex).opacity(0.15))
                                    .frame(width: 42, height: 42)
                                Image(systemName: account.iconName)
                                    .foregroundStyle(Color(hex: account.colorHex))
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text(account.name)
                                    .font(.body.weight(.medium))
                                Text(account.type.title)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            Text(Formatters.money(currentBalance))
                                .font(.body.bold().monospacedDigit())
                                .foregroundStyle(currentBalance >= 0 ? Color.primary : Color.red)
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            editingAccount = account
                        }
                        .swipeActions(edge: .trailing) {
                            if store.accounts.count > 1 {
                                Button(role: .destructive) {
                                    store.deleteAccount(id: account.id)
                                } label: {
                                    Label("刪除", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("帳戶")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddAccount = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAddAccount) {
                AccountEditorSheet()
            }
            .sheet(item: $editingAccount) { acc in
                AccountEditorSheet(editingAccount: acc)
            }
        }
    }
}

struct AccountEditorSheet: View {
    @Environment(LedgerStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let editingAccount: Account?

    @State private var name = ""
    @State private var type: AccountType = .cash
    @State private var initialBalanceText = "0"

    init(editingAccount: Account? = nil) {
        self.editingAccount = editingAccount
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("帳戶資訊") {
                    TextField("帳戶名稱（例如：玉山銀行、LINE Pay）", text: $name)
                    Picker("帳戶類型", selection: $type) {
                        ForEach(AccountType.allCases) { t in
                            Label(t.title, systemImage: t.defaultIcon).tag(t)
                        }
                    }
                    HStack {
                        Text("初始餘額")
                        Spacer()
                        TextField("0", text: $initialBalanceText)
                            .keyboardType(.numbersAndPunctuation)
                            .multilineTextAlignment(.trailing)
                    }
                }
            }
            .navigationTitle(editingAccount == nil ? "新增帳戶" : "編輯帳戶")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("儲存") {
                        let balance = Double(initialBalanceText) ?? 0
                        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
                        if var existing = editingAccount {
                            existing.name = trimmed
                            existing.type = type
                            existing.initialBalance = balance
                            existing.iconName = type.defaultIcon
                            existing.colorHex = type.defaultColorHex
                            store.updateAccount(existing)
                        } else {
                            let newAccount = Account(
                                name: trimmed,
                                type: type,
                                initialBalance: balance
                            )
                            store.addAccount(newAccount)
                        }
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                if let acc = editingAccount {
                    name = acc.name
                    type = acc.type
                    initialBalanceText = String(Int(acc.initialBalance))
                }
            }
        }
    }
}
