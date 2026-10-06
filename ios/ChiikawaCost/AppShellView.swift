import SwiftUI

struct AppShellView: View {
    @EnvironmentObject private var purchaseStore: PurchaseStore

    var body: some View {
        ContentView()
            .environmentObject(purchaseStore)
    }
}
