import SwiftUI

@main
struct ChiikawaCostApp: App {
    @StateObject private var store = PurchaseStore()

    var body: some Scene {
        WindowGroup {
            AppShellView()
                .environmentObject(store)
        }
    }
}
