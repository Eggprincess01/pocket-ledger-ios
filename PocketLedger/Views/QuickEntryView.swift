import SwiftUI

struct QuickEntryView: View {
    @Environment(LedgerStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let editingTransaction: Transaction?

    @State private var type: TransactionType = .expense
    @State private var amountText: String = ""
    @State private var selectedCategoryId: UUID?
    @State private var selectedAccountId: UUID?
    @State private var selectedToAccountId: UUID?
    @State private var date: Date = Date()
    @State private var note: String = ""
    @State private var showAddCategory = false

    @FocusState private var amountFocused: Bool

    init(editingTransaction: Transaction? = nil) {
        self.editingTransaction = editingTransaction
    }

    private var parsedAmount: Double {
        Double(amountText) ?? 0
    }

    private var availableCategories: [Category] {
        store.categories(for: type)
    }

    private var canSave: Bool {
        guard parsedAmount > 0, let accId = selectedAccountId else { return false }
        if type == .transfer {
            guard let toId = selectedToAccountId, toId != accId else { return false }
            return true
        }
        return selectedCategoryId != nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("類型", selection: $type) {
                        ForEach(TransactionType.allCases) { t in
                            Text(t.title).tag(t)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: type) { _, newType in
                        if newType != .transfer {
                            selectedCategoryId = store.categories(for: newType).first?.id
                        }
                    }

                    HStack(alignment: .firstTextBaseline) {
                        Text("$")
                            .font(.title2.bold())
                            .foregroundStyle(.secondary)
                        TextField("0", text: $amountText)
                            .keyboardType(.decimalPad)
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .focused($amountFocused)
                    }
                    .padding(.vertical, 4)
                }

                if type != .transfer {
                    Section {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 12) {
                            ForEach(availableCategories) { category in
                                let isSelected = selectedCategoryId == category.id
                                Button {
                                    selectedCategoryId = category.id
                                } label: {
                                    VStack(spacing: 6) {
                                        ZStack {
                                            Circle()
                                                .fill(isSelected ? Color(hex: category.colorHex) : Color(hex: category.colorHex).opacity(0.15))
                                                .frame(width: 44, height: 44)
                                            Image(systemName: category.iconName)
                                                .font(.system(size: 18))
                                                .foregroundStyle(isSelected ? .white : Color(hex: category.colorHex))
                                        }
                                        Text(category.name)
                                            .font(.caption)
                                            .lineLimit(1)
                                            .foregroundStyle(isSelected ? .primary : .secondary)
                                    }
                                    .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 6)
                    } header: {
                        HStack {
                            Text("分類")
                            Spacer()
                            Button("新增分類") {
                                showAddCategory = true
                            }
                            .font(.caption)
                        }
                    }
                }

                Section("帳戶與時間") {
                    Picker(type == .transfer ? "轉出帳戶" : "帳戶", selection: $selectedAccountId) {
                        ForEach(store.accounts) { account in
                            Label(account.name, systemImage: account.iconName)
                                .tag(Optional(account.id))
                        }
                    }

                    if type == .transfer {
                        Picker("轉入帳戶", selection: $selectedToAccountId) {
                            ForEach(store.accounts) { account in
                                Label(account.name, systemImage: account.iconName)
                                    .tag(Optional(account.id))
                            }
                        }
                    }

                    DatePicker("日期", selection: $date, displayedComponents: [.date])
                        .environment(\.locale, Locale(identifier: "zh_Hant_TW"))

                    TextField("備註（例如：午餐、高鐵票）", text: $note)
                }
            }
            .navigationTitle(editingTransaction == nil ? "快速記帳" : "編輯紀錄")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("儲存") {
                        saveTransaction()
                        dismiss()
                    }
                    .bold()
                    .disabled(!canSave)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("完成") { amountFocused = false }
                }
            }
            .sheet(isPresented: $showAddCategory) {
                AddCategorySheet(defaultType: type == .transfer ? .expense : type) { created in
                    if created.type == type {
                        selectedCategoryId = created.id
                    }
                }
            }
            .onAppear {
                setupInitialValues()
            }
        }
    }

    private func setupInitialValues() {
        if let tx = editingTransaction {
            type = tx.type
            amountText = tx.amount.truncatingRemainder(dividingBy: 1) == 0
                ? String(Int(tx.amount))
                : String(tx.amount)
            selectedCategoryId = tx.categoryId
            selectedAccountId = tx.accountId
            selectedToAccountId = tx.toAccountId
            date = tx.date
            note = tx.note
        } else {
            selectedCategoryId = store.categories(for: type).first?.id
            selectedAccountId = store.accounts.first?.id
            selectedToAccountId = store.accounts.dropFirst().first?.id ?? store.accounts.first?.id
            amountFocused = true
        }
    }

    private func saveTransaction() {
        guard let accountId = selectedAccountId else { return }
        let tx = Transaction(
            id: editingTransaction?.id ?? UUID(),
            type: type,
            amount: parsedAmount,
            date: date,
            categoryId: type == .transfer ? nil : selectedCategoryId,
            accountId: accountId,
            toAccountId: type == .transfer ? selectedToAccountId : nil,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        if editingTransaction == nil {
            store.addTransaction(tx)
        } else {
            store.updateTransaction(tx)
        }
    }
}

struct AddCategorySheet: View {
    @Environment(LedgerStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let defaultType: TransactionType
    var onCreated: ((Category) -> Void)?

    @State private var name = ""
    @State private var type: TransactionType
    @State private var selectedIcon = "tag.fill"
    @State private var selectedColor = "#007AFF"

    private let icons = [
        "tag.fill", "fork.knife", "cup.and.saucer.fill", "tram.fill",
        "car.fill", "bag.fill", "cart.fill", "gamecontroller.fill",
        "house.fill", "bolt.fill", "cross.case.fill", "book.fill",
        "gift.fill", "airplane", "briefcase.fill", "heart.fill"
    ]

    private let colors = [
        "#FF6B6B", "#FF9F1C", "#4ECDC4", "#45B7D1",
        "#007AFF", "#A55EEA", "#20BF6B", "#EB3B5A"
    ]

    init(defaultType: TransactionType = .expense, onCreated: ((Category) -> Void)? = nil) {
        self.defaultType = defaultType
        self.onCreated = onCreated
        _type = State(initialValue: defaultType == .transfer ? .expense : defaultType)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("基本資訊") {
                    TextField("分類名稱", text: $name)
                    Picker("類型", selection: $type) {
                        Text("支出").tag(TransactionType.expense)
                        Text("收入").tag(TransactionType.income)
                    }
                    .pickerStyle(.segmented)
                }

                Section("圖示") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 12) {
                        ForEach(icons, id: \.self) { icon in
                            Button {
                                selectedIcon = icon
                            } label: {
                                Image(systemName: icon)
                                    .font(.title3)
                                    .frame(width: 40, height: 40)
                                    .background(selectedIcon == icon ? Color(hex: selectedColor).opacity(0.2) : Color.clear)
                                    .foregroundStyle(selectedIcon == icon ? Color(hex: selectedColor) : .secondary)
                                    .clipShape(Circle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("顏色") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 8), spacing: 10) {
                        ForEach(colors, id: \.self) { hex in
                            Button {
                                selectedColor = hex
                            } label: {
                                Circle()
                                    .fill(Color(hex: hex))
                                    .frame(width: 28, height: 28)
                                    .overlay {
                                        if selectedColor == hex {
                                            Image(systemName: "checkmark")
                                                .font(.caption.bold())
                                                .foregroundStyle(.white)
                                        }
                                    }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("新增分類")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("新增") {
                        let cat = Category(
                            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                            type: type,
                            iconName: selectedIcon,
                            colorHex: selectedColor
                        )
                        store.addCategory(cat)
                        onCreated?(cat)
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}
