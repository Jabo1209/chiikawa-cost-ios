import SwiftUI
import UIKit

struct CatalogView: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var catalogStore = CatalogStore()
    @StateObject private var collectionStore = CollectionStore()
    @StateObject private var authStore = UsagiAuthStore()
    @StateObject private var networkMonitor = SyncNetworkMonitor()
    @State private var selectedItem: CatalogItem?
    @State private var showingSyncPrompt = false
    @State private var showingLogin = false
    @State private var syncing = false
    @State private var showingWishList = false
    @State private var wishIDs: Set<Int> = []
    @State private var showingPassport = false
    @State private var showingConflictPrompt = false
    @State private var conflictSnapshot: RemoteCollectionSnapshot?
    @State private var showingHelp = false
    @State private var showingResetPrompt = false
    @AppStorage("usagiDarkMode") private var darkMode = false

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack(spacing: 10) {
                            HStack(spacing: 8) {
                                Image(systemName: "magnifyingglass")
                                    .foregroundColor(UsagiTheme.mutedText)
                                TextField("搜尋名稱、尺寸或分類…", text: $catalogStore.searchText)
                                    .foregroundColor(UsagiTheme.text)
                                    .textInputAutocapitalization(.never)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 11)
                            .usagiGlass(cornerRadius: 999)

                            CatalogActionMenu(
                                darkMode: $darkMode,
                                searchText: $catalogStore.searchText,
                                authStore: authStore,
                                pendingCount: collectionStore.pendingChanges.count,
                                items: (catalogStore.catalog?.tabs ?? []).flatMap { $0.items },
                                collectionStore: collectionStore,
                                refresh: { Task { await catalogStore.refresh() } },
                                login: { showingLogin = true },
                                sync: { showingSyncPrompt = true },
                                signOut: { authStore.signOut() },
                                help: { showingHelp = true },
                                reset: { showingResetPrompt = true },
                                wishList: { if authStore.isSignedIn { showingWishList = true } else { showingLogin = true } },
                                passport: { if authStore.isSignedIn { showingPassport = true } else { showingLogin = true } }
                            )
                        }
                        if let tabs = catalogStore.catalog?.tabs, !tabs.isEmpty {
                            if let selectedTab = catalogStore.selectedTab {
                                CatalogTypeBar(types: catalogStore.typeNames(in: selectedTab), selected: $catalogStore.selectedTypeName)
                            }
                            CatalogFilterBar(selection: $catalogStore.filter)
                            CatalogGrid(
                                items: catalogStore.visibleItems(in: catalogStore.selectedTab ?? tabs[0], collectedIDs: collectionStore.collectedIDs, wantedIDs: collectionStore.wantedIDs),
                                collectedIDs: collectionStore.collectedIDs,
                                wantedIDs: collectionStore.wantedIDs,
                                onTap: { selectedItem = $0 },
                                onCollect: { toggleCollected($0) },
                                onWant: collectionStore.toggleWanted
                            )
                        } else if let errorMessage = catalogStore.errorMessage {
                            CatalogEmptyState(message: errorMessage, retry: { Task { await catalogStore.refresh() } })
                        } else {
                            CatalogEmptyState(message: "圖鑑載入中…", retry: nil)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 28)
                }
                .background(UsagiTheme.background.ignoresSafeArea())
                .scrollContentBackground(.hidden)
                .refreshable { await catalogStore.refresh() }
            .onChange(of: catalogStore.selectedTabName) { name in
                catalogStore.selectedTypeName = nil
                if let name { withAnimation { proxy.scrollTo(name, anchor: .top) } }
            }
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(item: $selectedItem) { item in
                CatalogItemSheet(
                    item: item,
                    isCollected: collectionStore.collectedIDs.contains(item.id),
                    isWanted: collectionStore.wantedIDs.contains(item.id),
                    canEditDetails: authStore.isSignedIn,
                    initialDetails: collectionStore.details(for: item.id),
                    toggleCollected: { toggleCollected(item.id) },
                    toggleWanted: { collectionStore.toggleWanted(item.id) },
                    saveDetails: { saveDetails($0, for: item.id) }
                )
            }
            .alert("同步收藏", isPresented: $showingSyncPrompt) {
                Button("稍後") {}
                Button(authStore.isSignedIn ? "同步到雲端" : "先登入") {
                    if authStore.isSignedIn { Task { await synchronize() } } else { showingLogin = true }
                }
            } message: {
                Text(authStore.isSignedIn ? "有 \(collectionStore.pendingChanges.count) 筆收藏變更尚未上傳。確認後才會寫入會員帳號。" : "收藏變更已保留在手機。登入後才能同步到會員帳號。")
            }
            .alert("收藏發生衝突", isPresented: $showingConflictPrompt) {
                Button("使用雲端版本", role: .destructive) { resolveConflictWithRemote() }
                Button("保留本機版本") { Task { await uploadPendingChanges() } }
                Button("稍後") {}
            } message: {
                Text("這些商品在其他裝置上也有變更。請選擇要保留哪一邊的收藏狀態。")
            }
            .alert("重設目前分類？", isPresented: $showingResetPrompt) {
                Button("取消", role: .cancel) {}
                Button("重設收藏", role: .destructive) { resetCurrentType() }
            } message: {
                Text("會清除目前分類的收藏勾選。登入後的變更仍需另外確認同步。")
            }
            .sheet(isPresented: $showingHelp) { UsagiHelpSheet() }
            .sheet(isPresented: $showingLogin) { LoginSheet(authStore: authStore) }
            .sheet(isPresented: $showingWishList) {
                WishListSheet(items: (catalogStore.catalog?.tabs ?? []).flatMap { $0.items }, selectedIDs: $wishIDs)
            }
            .sheet(isPresented: $showingPassport) {
                PassportSheet(catalog: catalogStore.catalog, collectedIDs: collectionStore.collectedIDs)
            }
        }
            .tint(UsagiTheme.accentPink)
            .preferredColorScheme(darkMode ? .dark : .light)
            .onChange(of: authStore.accessToken) { token in
                guard token != nil else { return }
                Task { await handleSignedInSession() }
            }
            .task {
                if authStore.accessToken != nil { await handleSignedInSession() }
            }
            .onChange(of: networkMonitor.isOnline) { online in
                // Network recovery never uploads by itself. It only asks for
                // consent when local changes are waiting and a user is signed in.
                if online, authStore.isSignedIn, !collectionStore.pendingChanges.isEmpty {
                    showingSyncPrompt = true
                }
            }
            .onChange(of: scenePhase) { phase in
                if phase == .active { Task { await catalogStore.refresh() } }
            }
    }

    private func synchronize() async {
        guard let userID = authStore.userID, !syncing else { return }
        syncing = true
        defer { syncing = false }
        do {
            let token = try await authStore.ensureValidAccessToken()
            let remote = try await SupabaseCollectionSync().fetchSnapshot(accessToken: token)
            let baseline = collectionStore.lastSyncedCollectedIDs ?? remote.collectedIDs
            let conflicts = collectionStore.pendingChanges.filter { change in
                baseline.contains(change.itemID) != remote.collectedIDs.contains(change.itemID) && change.collected != remote.collectedIDs.contains(change.itemID)
            }
            if !conflicts.isEmpty {
                conflictSnapshot = remote
                showingConflictPrompt = true
                return
            }
            try await uploadPendingChanges(token: token, userID: userID)
        } catch {
            authStore.errorMessage = "同步失敗：\(error.localizedDescription)"
        }
    }

    private func toggleCollected(_ itemID: Int) {
        collectionStore.toggleCollected(itemID)
        uploadImmediatelyIfOnline(itemID: itemID)
    }

    private func saveDetails(_ details: CollectionDetails, for itemID: Int) {
        collectionStore.saveDetails(details, for: itemID)
        uploadImmediatelyIfOnline(itemID: itemID)
    }

    private func uploadImmediatelyIfOnline(itemID: Int) {
        guard authStore.isSignedIn, networkMonitor.isOnline,
              let change = collectionStore.pendingChanges.first(where: { $0.itemID == itemID }) else { return }
        Task { await uploadImmediate(change) }
    }

    private func uploadImmediate(_ change: PendingCollectionChange) async {
        guard let token = try? await authStore.ensureValidAccessToken(), let userID = authStore.userID else { return }
        do {
            try await SupabaseCollectionSync().upload([change], accessToken: token, userID: userID)
            collectionStore.markSynchronized([change.itemID])
        } catch {
            // Keep the change in the local queue. A later network recovery will
            // ask whether the user wants to upload it.
        }
    }

    private func uploadPendingChanges() async {
        do {
            let token = try await authStore.ensureValidAccessToken()
            guard let userID = authStore.userID else { return }
            try await uploadPendingChanges(token: token, userID: userID)
        } catch { authStore.errorMessage = "同步失敗：\(error.localizedDescription)" }
    }

    private func uploadPendingChanges(token: String, userID: String) async throws {
        let pending = collectionStore.pendingChanges
        try await SupabaseCollectionSync().upload(pending, accessToken: token, userID: userID)
        collectionStore.markSynchronized(Set(pending.map(\.itemID)))
        let snapshot = try await SupabaseCollectionSync().fetchSnapshot(accessToken: token)
        collectionStore.applyRemoteCollected(snapshot.collectedIDs)
        collectionStore.applyRemoteDetails(snapshot.details)
        conflictSnapshot = nil
    }

    private func resolveConflictWithRemote() {
        guard let snapshot = conflictSnapshot else { return }
        let ids = Set(collectionStore.pendingChanges.map(\.itemID))
        collectionStore.applyRemoteCollected(snapshot.collectedIDs)
        collectionStore.applyRemoteDetails(snapshot.details)
        collectionStore.markSynchronized(ids)
        conflictSnapshot = nil
    }

    private func loadRemoteCollection() async {
        do {
            let validToken = try await authStore.ensureValidAccessToken()
            let snapshot = try await SupabaseCollectionSync().fetchSnapshot(accessToken: validToken)
            collectionStore.applyRemoteCollected(snapshot.collectedIDs)
            collectionStore.applyRemoteDetails(snapshot.details)
        } catch {
            authStore.errorMessage = "讀取雲端收藏失敗：\(error.localizedDescription)"
        }
    }

    private func handleSignedInSession() async {
        if collectionStore.pendingChanges.isEmpty {
            await loadRemoteCollection()
        } else {
            // 登入後保留手機上的離線狀態，先詢問使用者是否要上傳，避免被雲端快照覆蓋。
            showingSyncPrompt = true
        }
    }

    private func resetCurrentType() {
        guard let tab = catalogStore.selectedTab else { return }
        let ids = tab.items
            .filter { catalogStore.selectedTypeName == nil || $0.type == catalogStore.selectedTypeName }
            .map(\.id)
        collectionStore.resetCollected(ids)
    }
}

private struct PendingSyncBanner: View {
    let count: Int
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Label("有 \(count) 筆收藏變更待同步", systemImage: "arrow.triangle.2.circlepath")
                .font(.subheadline.weight(.semibold))
                .foregroundColor(UsagiTheme.text)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
        }
        .buttonStyle(.plain)
        .usagiGlass(cornerRadius: UsagiTheme.controlRadius, tint: UsagiTheme.accentPinkSoft)
    }
}

private struct CatalogActionMenu: View {
    @Binding var darkMode: Bool
    @Binding var searchText: String
    @ObservedObject var authStore: UsagiAuthStore
    let pendingCount: Int
    let items: [CatalogItem]
    @ObservedObject var collectionStore: CollectionStore
    let refresh: () -> Void
    let login: () -> Void
    let sync: () -> Void
    let signOut: () -> Void
    let help: () -> Void
    let reset: () -> Void
    let wishList: () -> Void
    let passport: () -> Void

    var body: some View {
        Menu {
            Button("重新整理", action: refresh)
            Button("清除搜尋") { searchText = "" }
            Button("說明", action: help)
            Button("重設圖鑑", role: .destructive, action: reset)
            Button(darkMode ? "切換淺色模式" : "切換深色模式") { darkMode.toggle() }
            Divider()
            if authStore.isSignedIn {
                Button("同步收藏", action: sync)
                Button("登出", role: .destructive, action: signOut)
            } else {
                Button("Google 登入", action: login)
            }
            Divider()
            Button("想收清單", action: wishList)
            Button("分享收藏護照", action: passport)
            NavigationLink("更新紀錄") { UsagiUpdatesView() }
            NavigationLink("收藏時間軸") { CollectionTimelineView(items: items, collectionStore: collectionStore, authStore: authStore) }
            NavigationLink("關於本站") { UsagiAboutView() }
            NavigationLink("隱私權政策") { UsagiPrivacyView() }
            NavigationLink("服務條款") { UsagiTermsView() }
        } label: {
            ZStack(alignment: .topTrailing) {
                Group {
                    if authStore.isSignedIn, let avatarURL = authStore.avatarURL {
                        AsyncImage(url: avatarURL) { phase in
                            if let image = phase.image { image.resizable().scaledToFill() }
                            else { Image(systemName: "person.crop.circle.fill").resizable() }
                        }
                    } else {
                        Image(systemName: "ellipsis.circle")
                    }
                }
                .frame(width: 38, height: 38)
                .clipShape(Circle())
                .foregroundColor(UsagiTheme.text)
                .usagiGlass(cornerRadius: 999)

                if pendingCount > 0 {
                    Text(pendingCount > 99 ? "99+" : "\(pendingCount)")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 4)
                        .frame(minWidth: 16, minHeight: 16)
                        .background(UsagiTheme.accentPink, in: Capsule())
                        .overlay { Capsule().stroke(UsagiTheme.background, lineWidth: 2) }
                }
            }
        }
        .menuOrder(.fixed)
    }
}

private struct WishListSheet: View {
    @Environment(\.dismiss) private var dismiss
    let items: [CatalogItem]
    @Binding var selectedIDs: Set<Int>
    @State private var withNames = true
    @State private var preview: UIImage?

    private var selectedItems: [CatalogItem] { items.filter { selectedIDs.contains($0.id) } }

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                HStack {
                    Text("已選 \(selectedItems.count) 個").font(.subheadline.weight(.semibold)).foregroundColor(UsagiTheme.text)
                    Spacer()
                    Picker("樣式", selection: $withNames) {
                        Text("帶名字").tag(true)
                        Text("只有圖").tag(false)
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 150)
                }
                .padding(.horizontal, 16)

                if selectedItems.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "heart").font(.system(size: 42)).foregroundColor(UsagiTheme.accentPink)
                        Text("還沒有選擇想收的商品").foregroundColor(UsagiTheme.mutedText)
                        Text("從下方點選卡片加入清單").font(.caption).foregroundColor(UsagiTheme.mutedText)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                            ForEach(items) { item in
                                WishPickerCard(item: item, selected: selectedIDs.contains(item.id)) {
                                    if selectedIDs.contains(item.id) { selectedIDs.remove(item.id) } else { selectedIDs.insert(item.id) }
                                    renderPreview()
                                }
                            }
                        }
                        .padding(16)
                    }
                }
            }
            .background(UsagiTheme.background)
            .navigationTitle("想收清單")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("關閉") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    if let preview, let data = preview.pngData() {
                        ShareLink(item: data, preview: SharePreview("想收清單", image: Image(uiImage: preview))) {
                            Image(systemName: "square.and.arrow.up")
                        }
                        .disabled(selectedItems.isEmpty)
                    }
                }
            }
            .onChange(of: withNames) { _ in renderPreview() }
            .task { renderPreview() }
        }
        .presentationDetents([.large])
        .tint(UsagiTheme.accentPink)
    }

    private func renderPreview() {
        guard !selectedItems.isEmpty else { preview = nil; return }
        var renderer = ImageRenderer(content: WishImageCanvas(items: selectedItems, withNames: withNames))
        renderer.scale = 3
        preview = renderer.uiImage
    }
}

private struct PassportSheet: View {
    @Environment(\.dismiss) private var dismiss
    let catalog: SiteCatalog?
    let collectedIDs: Set<Int>
    @State private var nickname = ""
    @State private var bio = ""
    @State private var passportURL: URL?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("分享目前已收藏的快照。朋友開啟連結後會看到唯讀的收藏護照，不會改動你的資料。")
                        .font(.subheadline).foregroundColor(UsagiTheme.mutedText)
                }
                Section("護照資訊") {
                    TextField("收藏家暱稱（選填）", text: $nickname)
                        .onChange(of: nickname) { value in nickname = String(value.prefix(20)); passportURL = nil }
                    TextField("一句介紹（選填）", text: $bio, axis: .vertical)
                        .lineLimit(2...4)
                        .onChange(of: bio) { value in bio = String(value.prefix(50)); passportURL = nil }
                }
                Section("收藏統計") {
                    LabeledContent("已收藏", value: "\(collectedIDs.count) 件")
                    LabeledContent("圖鑑總數", value: "\((catalog?.tabs ?? []).flatMap { $0.items }.count) 件")
                }
                if let passportURL {
                    Section {
                        ShareLink(item: passportURL) { Label("分享收藏護照連結", systemImage: "square.and.arrow.up") }
                        Text(passportURL.absoluteString).font(.caption2).foregroundColor(UsagiTheme.mutedText).textSelection(.enabled)
                    }
                } else {
                    Section { Button("產生收藏護照") { generate() }.buttonStyle(UsagiPrimaryButtonStyle()).disabled(catalog == nil || collectedIDs.isEmpty) }
                }
            }
            .scrollContentBackground(.hidden)
            .background(UsagiTheme.background)
            .navigationTitle("收藏護照")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("關閉") { dismiss() } } }
        }
        .tint(UsagiTheme.accentPink)
    }

    private func generate() {
        guard let catalog else { return }
        passportURL = UsagiPassportEncoder.makeURL(catalog: catalog, collectedIDs: collectedIDs, nickname: nickname, bio: bio)
    }
}

private struct WishPickerCard: View {
    let item: CatalogItem
    let selected: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                CachedCatalogImage(path: item.img)
                    .frame(maxWidth: .infinity)
                    .aspectRatio(1, contentMode: .fit)
                    .background(UsagiTheme.surfaceSoft, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                Text(item.name).font(.caption.weight(.semibold)).foregroundColor(UsagiTheme.text).lineLimit(2)
            }
            .padding(8)
            .background(selected ? UsagiTheme.accentPinkSoft : UsagiTheme.surface, in: RoundedRectangle(cornerRadius: UsagiTheme.cardRadius, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: UsagiTheme.cardRadius, style: .continuous).stroke(selected ? UsagiTheme.accentPink : UsagiTheme.border, lineWidth: selected ? 1.5 : 1) }
        }
        .buttonStyle(.plain)
    }
}

private struct WishImageCanvas: View {
    let items: [CatalogItem]
    let withNames: Bool
    private var columns: [GridItem] { Array(repeating: GridItem(.flexible(), spacing: 10), count: withNames ? 4 : 6) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("想收清單").font(.system(size: 24, weight: .bold, design: .rounded)).foregroundColor(UsagiTheme.text)
            HStack {
                Text("共 \(items.count) 個").font(.caption).foregroundColor(UsagiTheme.mutedText)
                Spacer()
                Text(Date.now.formatted(.dateTime.year().month().day())).font(.caption).foregroundColor(UsagiTheme.mutedText)
            }
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(items) { item in
                    VStack(spacing: 5) {
                        CachedCatalogImage(path: item.img)
                            .frame(maxWidth: .infinity)
                            .aspectRatio(1, contentMode: .fit)
                            .background(Color.white, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        if withNames { Text(item.name).font(.system(size: 10, weight: .semibold)).foregroundColor(UsagiTheme.text).lineLimit(2).multilineTextAlignment(.center) }
                    }
                    .padding(6)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
        .padding(20)
        .frame(width: 360)
        .background(Color(hex: 0xFDEFC8))
    }
}

private struct LoginSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var authStore: UsagiAuthStore
    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Image(systemName: "person.crop.circle.badge.checkmark").font(.system(size: 48)).foregroundColor(UsagiTheme.accentPink)
                Text("登入兔兔收藏圖鑑").font(.title3.weight(.bold)).foregroundColor(UsagiTheme.text)
                Text("登入後可以把本機收藏同步到同一個 Google 帳號。登入前，所有資料仍會保留在手機裡。")
                    .font(.subheadline).foregroundColor(UsagiTheme.mutedText).multilineTextAlignment(.center)
                Button("使用 Google 登入") { authStore.signIn() }.buttonStyle(UsagiPrimaryButtonStyle()).disabled(authStore.isSigningIn)
                if let errorMessage = authStore.errorMessage { Text(errorMessage).font(.caption).foregroundColor(UsagiTheme.danger).multilineTextAlignment(.center) }
            }
            .padding(28)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(UsagiTheme.background.ignoresSafeArea())
            .navigationTitle("登入")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("關閉") { dismiss() } } }
        }
        .tint(UsagiTheme.accentPink)
        .onChange(of: authStore.isSignedIn) { signedIn in
            if signedIn { dismiss() }
        }
    }
}

private struct CatalogHeader: View {
    let catalog: SiteCatalog?
    let isLoading: Bool
    let isSignedIn: Bool
    let refresh: () -> Void
    let login: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(catalog?.siteTitle ?? "兔兔收藏圖鑑")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundColor(UsagiTheme.text)
                    Text(catalog?.subtitle ?? "來幫兔兔點點名 ✧")
                        .font(.subheadline)
                        .foregroundColor(UsagiTheme.mutedText)
                }
                Spacer()
                if !isSignedIn {
                    Button("Google 登入", action: login)
                        .font(.caption.weight(.semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(UsagiTheme.accentPink, in: Capsule())
                }
                Button(action: refresh) {
                    Image(systemName: isLoading ? "arrow.triangle.2.circlepath" : "arrow.clockwise")
                        .font(.headline)
                        .foregroundColor(UsagiTheme.text)
                        .padding(10)
                        .background(UsagiTheme.surface, in: Circle())
                        .overlay { Circle().stroke(UsagiTheme.border, lineWidth: 1) }
                }
                .disabled(isLoading)
            }
            Text("收藏 \((catalog?.tabs ?? []).flatMap { $0.items }.count) 件兔兔商品")
                .font(.caption.weight(.medium))
                .foregroundColor(UsagiTheme.mutedText)
        }
        .padding(18)
        .usagiGlass(cornerRadius: UsagiTheme.panelRadius)
    }
}

private struct CatalogTabBar: View {
    let tabs: [CatalogTab]
    @Binding var selected: String?

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(tabs) { tab in
                    Button { withAnimation(.easeOut(duration: 0.18)) { selected = tab.name } } label: {
                        Text(tab.name)
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(selected == tab.name ? .white : UsagiTheme.text)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                    }
                    .buttonStyle(.plain)
                    .usagiGlass(cornerRadius: 999, tint: selected == tab.name ? UsagiTheme.accentPink : nil)
                }
            }
        }
    }
}

private struct CatalogFilterBar: View {
    @Binding var selection: CatalogFilter

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(CatalogFilter.allCases) { filter in
                    Button { withAnimation(.easeOut(duration: 0.16)) { selection = filter } } label: {
                        Text(filter.rawValue)
                            .font(.caption.weight(.semibold))
                            .foregroundColor(selection == filter ? UsagiTheme.accentPink : UsagiTheme.mutedText)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 7)
                    }
                    .buttonStyle(.plain)
                    .usagiGlass(cornerRadius: 999, tint: selection == filter ? UsagiTheme.accentPinkSoft : nil)
                }
            }
        }
    }
}

private struct CatalogTypeBar: View {
    let types: [String]
    @Binding var selected: String?

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Button("全部") { selected = nil }
                    .font(.caption.weight(.semibold))
                    .foregroundColor(selected == nil ? UsagiTheme.accentPink : UsagiTheme.mutedText)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .usagiGlass(cornerRadius: 999, tint: selected == nil ? UsagiTheme.accentPinkSoft : nil)
                ForEach(types, id: \.self) { type in
                    Button(type) { selected = type }
                        .font(.caption.weight(.semibold))
                        .foregroundColor(selected == type ? UsagiTheme.accentPink : UsagiTheme.mutedText)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .usagiGlass(cornerRadius: 999, tint: selected == type ? UsagiTheme.accentPinkSoft : nil)
                }
            }
        }
    }
}

private struct CatalogGrid: View {
    let items: [CatalogItem]
    let collectedIDs: Set<Int>
    let wantedIDs: Set<Int>
    let onTap: (CatalogItem) -> Void
    let onCollect: (Int) -> Void
    let onWant: (Int) -> Void

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            ForEach(items) { item in
                CatalogCard(
                    item: item,
                    collected: collectedIDs.contains(item.id),
                    wanted: wantedIDs.contains(item.id),
                    onTap: { onTap(item) },
                    onCollect: { onCollect(item.id) },
                    onWant: { onWant(item.id) }
                )
            }
        }
    }
}

private struct CatalogCard: View {
    let item: CatalogItem
    let collected: Bool
    let wanted: Bool
    let onTap: () -> Void
    let onCollect: () -> Void
    let onWant: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(UsagiTheme.surfaceSoft)
                CachedCatalogImage(path: item.img)
                    .frame(width: 118, height: 118)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 7, style: .continuous))

                HStack(spacing: 5) {
                    if wanted { Image(systemName: "heart.fill") }
                    if collected { Image(systemName: "checkmark") }
                }
                .font(.caption.weight(.bold))
                .foregroundColor(.white)
                .padding(7)
                .background(collected ? UsagiTheme.accentPink : UsagiTheme.accent, in: Capsule())
                .padding(7)
            }
            .overlay(alignment: .topLeading) {
                Button(action: onTap) {
                    Image(systemName: "info.circle.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(UsagiTheme.accentPink)
                        .padding(7)
                        .background(UsagiTheme.surface, in: Circle())
                }
                .buttonStyle(.plain)
                .padding(6)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 136)

            Text(item.name)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(UsagiTheme.text)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .frame(height: 38, alignment: .top)
            if let size = item.size, !size.isEmpty {
                Text(size).font(.caption).foregroundColor(UsagiTheme.mutedText).lineLimit(1)
                    .frame(maxWidth: .infinity)
                    .frame(height: 18, alignment: .top)
            } else {
                Color.clear.frame(height: 18)
            }
            HStack(spacing: 6) {
                Button(action: onWant) { Image(systemName: wanted ? "heart.fill" : "heart") }
                Spacer()
            }
            .font(.subheadline)
            .foregroundColor(UsagiTheme.accentPink)
            .buttonStyle(.plain)
        }
        .padding(10)
        .background(UsagiTheme.surface, in: RoundedRectangle(cornerRadius: UsagiTheme.cardRadius, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: UsagiTheme.cardRadius, style: .continuous).stroke(collected ? UsagiTheme.accentPink : UsagiTheme.border, lineWidth: collected ? 1.5 : 1) }
        .shadow(color: .black.opacity(0.04), radius: 7, y: 3)
        .contentShape(Rectangle())
        .onTapGesture(perform: onCollect)
    }
}

private struct CatalogItemSheet: View {
    @Environment(\.dismiss) private var dismiss
    let item: CatalogItem
    let isCollected: Bool
    let isWanted: Bool
    let canEditDetails: Bool
    @State private var details: CollectionDetails
    let toggleCollected: () -> Void
    let toggleWanted: () -> Void
    let saveDetails: (CollectionDetails) -> Void

    init(item: CatalogItem, isCollected: Bool, isWanted: Bool, canEditDetails: Bool, initialDetails: CollectionDetails, toggleCollected: @escaping () -> Void, toggleWanted: @escaping () -> Void, saveDetails: @escaping (CollectionDetails) -> Void) {
        self.item = item
        self.isCollected = isCollected
        self.isWanted = isWanted
        self.canEditDetails = canEditDetails
        self._details = State(initialValue: initialDetails)
        self.toggleCollected = toggleCollected
        self.toggleWanted = toggleWanted
        self.saveDetails = saveDetails
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    CachedCatalogImage(path: item.img)
                    .frame(maxWidth: .infinity)
                    .frame(height: 260)
                    .background(UsagiTheme.surfaceSoft, in: RoundedRectangle(cornerRadius: UsagiTheme.cardRadius, style: .continuous))
                    Text(item.name).font(.title2.weight(.bold)).foregroundColor(UsagiTheme.text)
                    if let type = item.type { Label(type, systemImage: "tag").foregroundColor(UsagiTheme.mutedText) }
                    if let size = item.size { Label(size, systemImage: "ruler").foregroundColor(UsagiTheme.mutedText) }
                    HStack(spacing: 10) {
                        Button(isCollected ? "取消收藏" : "加入收藏", action: toggleCollected).buttonStyle(UsagiPrimaryButtonStyle())
                        Button(isWanted ? "取消想收" : "加入想收", action: toggleWanted).buttonStyle(UsagiSecondaryButtonStyle())
                    }
                    CollectionDetailsEditor(details: $details, editable: canEditDetails && isCollected, save: saveDetails)
                }
                .padding(16)
            }
            .background(UsagiTheme.background.ignoresSafeArea())
            .navigationTitle("商品資訊")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("關閉") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
        .tint(UsagiTheme.accentPink)
    }
}

private struct CollectionDetailsEditor: View {
    @Binding var details: CollectionDetails
    let editable: Bool
    let save: (CollectionDetails) -> Void

    private var receivedDate: Binding<Date> {
        Binding(get: { details.receivedOn ?? Date() }, set: { details.receivedOn = $0 })
    }

    private var purchaseDate: Binding<Date> {
        Binding(get: { details.purchaseDate ?? Date() }, set: { details.purchaseDate = $0 })
    }

    private var receivedToggle: Binding<Bool> {
        Binding(get: { details.receivedOn != nil }, set: { details.receivedOn = $0 ? (details.receivedOn ?? Date()) : nil })
    }

    private var purchaseToggle: Binding<Bool> {
        Binding(get: { details.purchaseDate != nil }, set: { details.purchaseDate = $0 ? (details.purchaseDate ?? Date()) : nil })
    }

    private var purchasePrice: Binding<Double> {
        Binding(get: { details.purchasePrice ?? 0 }, set: { details.purchasePrice = $0 == 0 ? nil : $0 })
    }

    private var shippingFee: Binding<Double> {
        Binding(get: { details.shippingFee ?? 0 }, set: { details.shippingFee = $0 == 0 ? nil : $0 })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("私人收藏資料").font(.headline).foregroundColor(UsagiTheme.text)
            if !editable { Text("登入並收藏後才能編輯購買與收藏資料").font(.caption).foregroundColor(UsagiTheme.mutedText) }
            Toggle("已填寫收到日期", isOn: receivedToggle).disabled(!editable)
            if details.receivedOn != nil { DatePicker("收到日期", selection: receivedDate, displayedComponents: .date).disabled(!editable) }
            Toggle("已填寫購買日期", isOn: purchaseToggle).disabled(!editable)
            if details.purchaseDate != nil { DatePicker("購買日期", selection: purchaseDate, displayedComponents: .date).disabled(!editable) }
            CatalogMoneyField(title: "入手價格", value: purchasePrice).disabled(!editable)
            CatalogMoneyField(title: "運費", value: shippingFee).disabled(!editable)
            TextField("購買平台", text: $details.purchasePlatform).disabled(!editable)
            TextField("備註", text: $details.notes, axis: .vertical).lineLimit(3...6).disabled(!editable)
            Button("儲存資料") { save(details) }.buttonStyle(UsagiPrimaryButtonStyle()).disabled(!editable)
        }
        .padding(14)
        .background(UsagiTheme.surface, in: RoundedRectangle(cornerRadius: UsagiTheme.cardRadius, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: UsagiTheme.cardRadius, style: .continuous).stroke(UsagiTheme.border, lineWidth: 1) }
    }
}

private struct CatalogMoneyField: View {
    let title: String
    @Binding var value: Double
    @State private var text: String

    init(title: String, value: Binding<Double>) {
        self.title = title
        self._value = value
        self._text = State(initialValue: value.wrappedValue == 0 ? "" : String(format: "%g", value.wrappedValue))
    }

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            TextField("未記錄", text: $text)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 140)
                .onChange(of: text) { newValue in
                    let normalized = newValue.replacingOccurrences(of: ",", with: "")
                    if normalized != newValue { text = normalized }
                    value = max(0, Double(normalized) ?? 0)
                }
        }
    }
}

private struct CatalogEmptyState: View {
    let message: String
    let retry: (() -> Void)?
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "books.vertical").font(.system(size: 42)).foregroundColor(UsagiTheme.accentPink)
            Text(message).font(.subheadline).foregroundColor(UsagiTheme.mutedText).multilineTextAlignment(.center)
            if let retry { Button("重新載入", action: retry).buttonStyle(UsagiPrimaryButtonStyle()) }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 72)
    }
}
