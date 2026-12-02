import SwiftUI

struct ContentView: View {
    @State private var selectedMonth = Date()

    var body: some View {
        TabView {
            TransactionsView(selectedMonth: $selectedMonth)
                .tabItem {
                    Label("明細", systemImage: "list.bullet.rectangle.portrait")
                }

            ReportsView(selectedMonth: $selectedMonth)
                .tabItem {
                    Label("報表", systemImage: "chart.pie.fill")
                }

            AccountsView()
                .tabItem {
                    Label("帳戶", systemImage: "creditcard.fill")
                }

            BudgetSettingsView(selectedMonth: $selectedMonth)
                .tabItem {
                    Label("預算設定", systemImage: "slider.horizontal.3")
                }
        }
    }
}
