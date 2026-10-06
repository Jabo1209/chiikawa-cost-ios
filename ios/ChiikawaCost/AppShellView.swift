import SwiftUI

struct AppShellView: View {
    @EnvironmentObject private var purchaseStore: PurchaseStore

    var body: some View {
        TabView {
            ContentView()
                .environmentObject(purchaseStore)
                .tabItem { Label("敗家紀錄", systemImage: "bag.fill") }
            CatalogView()
                .tabItem { Label("兔兔圖鑑", systemImage: "heart.text.square.fill") }
        }
        .tint(UsagiTheme.accentPink)
    }
}

