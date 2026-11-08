import SwiftUI

struct AppShellView: View {
    @EnvironmentObject private var purchaseStore: PurchaseStore
    @AppStorage("usagiDarkMode") private var darkMode = false

    var body: some View {
        TabView {
            Tab {
                ContentView()
            } label: {
                PulsoLabel(title: "紀錄", iconKey: "list")
            }

            Tab {
                MonthlySpendingView()
            } label: {
                PulsoLabel(title: "每月花費", iconKey: "chart-bar", solid: true)
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .environmentObject(purchaseStore)
        .tint(UsagiTheme.accentPink)
        .preferredColorScheme(darkMode ? .dark : .light)
    }
}
