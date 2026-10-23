import SwiftUI

struct AppShellView: View {
    @EnvironmentObject private var purchaseStore: PurchaseStore
    @AppStorage("usagiDarkMode") private var darkMode = false

    var body: some View {
        TabView {
            Tab("紀錄", systemImage: "list.bullet") {
                ContentView()
            }

            Tab("每月花費", systemImage: "chart.bar.fill") {
                MonthlySpendingView()
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .environmentObject(purchaseStore)
        .tint(UsagiTheme.accentPink)
        .preferredColorScheme(darkMode ? .dark : .light)
    }
}
