import SwiftUI

@main
struct PocketLedgerApp: App {
    @State private var store = LedgerStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
        }
    }
}
