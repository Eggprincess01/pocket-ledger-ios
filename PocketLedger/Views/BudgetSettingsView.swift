import SwiftUI
import UniformTypeIdentifiers

struct BudgetSettingsView: View {
    @Environment(LedgerStore.self) private var store
    @Binding var selectedMonth: Date

    @State private var budgetInput: String = ""
    @State private var editingCategory: Category?
    @State private var showAddCategory = false

    @State private var jsonDocument: TextDataDocument?
    @State private var csvDocument: TextDataDocument?
    @State private var showJSONExporter = false
    @State private var showCSVExporter = false
    @State private var showJSONImporter = false
    @State private var alertMessage: String?

    private var totalStatus: BudgetStatus {
        store.budgetStatus(in: selectedMonth)
    }

    var body: some View {
        NavigationStack {
            List {
                // Monthly Total Budget
                Section {
                    HStack {
                        Text("每月總預算")
                        Spacer()
                        TextField("20000", text: $budgetInput)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 110)
                        Button("套用") {
                            if let val = Double(budgetInput) {
                                store.updateMonthlyBudget(val)
                                alertMessage = "已更新每月總預算為 \(Formatters.money(val))"
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                    }

                    if totalStatus.limit > 0 {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("本月已支出 \(Formatters.money(totalStatus.spent))")
                                    .font(.caption)
                                Spacer()
                                Text(statusBadgeText(totalStatus))
                                    .font(.caption.bold())
                                    .foregroundStyle(statusColor(totalStatus.level))
                            }
                            ProgressView(value: min(totalStatus.ratio, 1.0))
                                .tint(statusColor(totalStatus.level))
                        }
                        .padding(.vertical, 4)
                    }
                } header: {
                    Text("總預算設定（\(Formatters.monthTitle(selectedMonth))）")
                } footer: {
                    Text("當支出達預算 80% 會顯示橘色提醒，超過 100% 會顯示紅色超支警示。")
                }

                // Per-category Budgets
                Section {
                    ForEach(store.categories(for: .expense)) { cat in
                        let catStatus = store.categoryBudgetStatus(for: cat, in: selectedMonth)
                        Button {
                            editingCategory = cat
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Image(systemName: cat.iconName)
                                        .foregroundStyle(Color(hex: cat.colorHex))
                                        .frame(width: 24)
                                    Text(cat.name)
                                        .foregroundStyle(.primary)
                                    Spacer()
                                    if let limit = cat.monthlyBudget, limit > 0 {
                                        Text(Formatters.money(limit))
                                            .font(.subheadline.monospacedDigit())
                                            .foregroundStyle(.secondary)
                                    } else {
                                        Text("未設定")
                                            .font(.caption)
                                            .foregroundStyle(.tertiary)
                                    }
                                }

                                if let st = catStatus {
                                    ProgressView(value: min(st.ratio, 1.0))
                                        .tint(statusColor(st.level))
                                    HStack {
                                        Text("已用 \(Formatters.money(st.spent))")
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                        Spacer()
                                        Text(statusBadgeText(st))
                                            .font(.caption2.bold())
                                            .foregroundStyle(statusColor(st.level))
                                    }
                                }
                            }
                        }
                        .swipeActions(edge: .trailing) {
                            if store.categories(for: .expense).count > 1 {
                                Button(role: .destructive) {
                                    store.deleteCategory(id: cat.id)
                                } label: {
                                    Label("刪除", systemImage: "trash")
                                }
                            }
                        }
                    }
                } header: {
                    HStack {
                        Text("分類預算與管理")
                        Spacer()
                        Button("新增分類") {
                            showAddCategory = true
                        }
                        .font(.caption)
                    }
                }

                // Backup & Export
                Section("本機備份與匯出") {
                    Button {
                        do {
                            let data = try store.exportJSON()
                            jsonDocument = TextDataDocument(data: data)
                            showJSONExporter = true
                        } catch {
                            alertMessage = "匯出失敗：\(error.localizedDescription)"
                        }
                    } label: {
                        Label("匯出 JSON 完整備份", systemImage: "square.and.arrow.up")
                    }

                    Button {
                        showJSONImporter = true
                    } label: {
                        Label("從 JSON 備份還原", systemImage: "square.and.arrow.down")
                    }

                    Button {
                        let csv = store.exportCSV()
                        if let data = csv.data(using: .utf8) {
                            csvDocument = TextDataDocument(data: data)
                            showCSVExporter = true
                        }
                    } label: {
                        Label("匯出 CSV 明細報表", systemImage: "tablecells")
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("預算與設定")
            .onAppear {
                budgetInput = String(Int(store.monthlyTotalBudget))
            }
            .sheet(item: $editingCategory) { cat in
                CategoryBudgetSheet(category: cat)
            }
            .sheet(isPresented: $showAddCategory) {
                AddCategorySheet()
            }
            .fileExporter(
                isPresented: $showJSONExporter,
                document: jsonDocument,
                contentType: .json,
                defaultFilename: "PocketLedger_Backup"
            ) { result in
                if case .success = result {
                    alertMessage = "JSON 備份匯出成功"
                } else if case .failure(let err) = result {
                    alertMessage = "匯出失敗：\(err.localizedDescription)"
                }
            }
            .fileExporter(
                isPresented: $showCSVExporter,
                document: csvDocument,
                contentType: .commaSeparatedText,
                defaultFilename: "PocketLedger_Transactions"
            ) { result in
                if case .success = result {
                    alertMessage = "CSV 報表匯出成功"
                } else if case .failure(let err) = result {
                    alertMessage = "匯出失敗：\(err.localizedDescription)"
                }
            }
            .fileImporter(
                isPresented: $showJSONImporter,
                allowedContentTypes: [.json],
                allowsMultipleSelection: false
            ) { result in
                switch result {
                case .success(let urls):
                    guard let url = urls.first else { return }
                    let scoped = url.startAccessingSecurityScopedResource()
                    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                    do {
                        let data = try Data(contentsOf: url)
                        try store.importJSON(data)
                        budgetInput = String(Int(store.monthlyTotalBudget))
                        alertMessage = "備份還原成功！"
                    } catch {
                        alertMessage = "還原失敗：檔案格式不正確"
                    }
                case .failure(let err):
                    alertMessage = "選擇檔案失敗：\(err.localizedDescription)"
                }
            }
            .alert("提示", isPresented: Binding(
                get: { alertMessage != nil },
                set: { if !$0 { alertMessage = nil } }
            )) {
                Button("確定", role: .cancel) {}
            } message: {
                Text(alertMessage ?? "")
            }
        }
    }

    private func statusColor(_ level: BudgetAlertLevel) -> Color {
        switch level {
        case .exceeded: return .red
        case .warning: return .orange
        default: return .green
        }
    }

    private func statusBadgeText(_ status: BudgetStatus) -> String {
        switch status.level {
        case .exceeded:
            return "超支 \(Formatters.money(abs(status.remaining)))"
        case .warning:
            return "已用 \(Int(status.ratio * 100))%（接近上限）"
        case .normal:
            return "剩餘 \(Formatters.money(status.remaining))"
        case .unset:
            return "未設定"
        }
    }
}

struct CategoryBudgetSheet: View {
    @Environment(LedgerStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let category: Category
    @State private var limitText = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("設定「\(category.name)」每月預算") {
                    TextField("輸入金額（留空或 0 表示不限制）", text: $limitText)
                        .keyboardType(.numberPad)
                }
            }
            .navigationTitle("分類預算")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("儲存") {
                        var updated = category
                        let val = Double(limitText) ?? 0
                        updated.monthlyBudget = val > 0 ? val : nil
                        store.updateCategory(updated)
                        dismiss()
                    }
                }
            }
            .onAppear {
                if let b = category.monthlyBudget, b > 0 {
                    limitText = String(Int(b))
                }
            }
        }
    }
}

struct TextDataDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json, .commaSeparatedText] }
    var data: Data

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        self.data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
