import SwiftUI

struct CatalogView: View {
    @StateObject private var catalogStore = CatalogStore()
    @StateObject private var collectionStore = CollectionStore()
    @State private var selectedItem: CatalogItem?

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        CatalogHeader(catalog: catalogStore.catalog, isLoading: catalogStore.isLoading, refresh: { Task { await catalogStore.refresh() } })
                        if let tabs = catalogStore.catalog?.tabs, !tabs.isEmpty {
                            CatalogTabBar(tabs: tabs, selected: $catalogStore.selectedTabName)
                            CatalogFilterBar(selection: $catalogStore.filter)
                            CatalogGrid(
                                items: catalogStore.visibleItems(in: catalogStore.selectedTab ?? tabs[0], collectedIDs: collectionStore.collectedIDs, wantedIDs: collectionStore.wantedIDs),
                                collectedIDs: collectionStore.collectedIDs,
                                wantedIDs: collectionStore.wantedIDs,
                                onTap: { selectedItem = $0 },
                                onCollect: collectionStore.toggleCollected,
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
                .onChange(of: catalogStore.selectedTabName) { name in
                    if let name { withAnimation { proxy.scrollTo(name, anchor: .top) } }
                }
            }
            .navigationTitle("兔兔收藏圖鑑")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("重新整理") { Task { await catalogStore.refresh() } }
                        Button("清除搜尋") { catalogStore.searchText = "" }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .foregroundColor(UsagiTheme.text)
                    }
                }
            }
            .searchable(text: $catalogStore.searchText, prompt: "搜尋名稱、尺寸或分類…")
            .sheet(item: $selectedItem) { item in
                CatalogItemSheet(
                    item: item,
                    isCollected: collectionStore.collectedIDs.contains(item.id),
                    isWanted: collectionStore.wantedIDs.contains(item.id),
                    toggleCollected: { collectionStore.toggleCollected(item.id) },
                    toggleWanted: { collectionStore.toggleWanted(item.id) }
                )
            }
        }
        .tint(UsagiTheme.accentPink)
    }
}

private struct CatalogHeader: View {
    let catalog: SiteCatalog?
    let isLoading: Bool
    let refresh: () -> Void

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
        .background(UsagiTheme.surface, in: RoundedRectangle(cornerRadius: UsagiTheme.panelRadius, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: UsagiTheme.panelRadius, style: .continuous).stroke(UsagiTheme.border, lineWidth: 1) }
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
                            .background(selected == tab.name ? UsagiTheme.accentPink : UsagiTheme.surface, in: Capsule())
                            .overlay { Capsule().stroke(selected == tab.name ? .clear : UsagiTheme.border, lineWidth: 1) }
                    }
                    .buttonStyle(.plain)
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
                            .background(selection == filter ? UsagiTheme.accentPinkSoft : UsagiTheme.surfaceSoft, in: Capsule())
                    }
                    .buttonStyle(.plain)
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
                AsyncImage(url: URL(string: item.img)) { phase in
                    switch phase {
                    case .success(let image): image.resizable().scaledToFit()
                    default: Image(systemName: "photo").font(.title2).foregroundColor(UsagiTheme.mutedText)
                    }
                }
                .frame(maxWidth: .infinity)
                .aspectRatio(1, contentMode: .fit)
                .background(UsagiTheme.surfaceSoft, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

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
            Text(item.name)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(UsagiTheme.text)
                .lineLimit(2)
            if let size = item.size, !size.isEmpty {
                Text(size).font(.caption).foregroundColor(UsagiTheme.mutedText).lineLimit(1)
            }
            HStack(spacing: 6) {
                Button(action: onCollect) { Image(systemName: collected ? "checkmark.circle.fill" : "circle") }
                Button(action: onWant) { Image(systemName: wanted ? "heart.fill" : "heart") }
                Spacer()
                Button(action: onTap) { Image(systemName: "info.circle") }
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
        .onTapGesture(perform: onTap)
    }
}

private struct CatalogItemSheet: View {
    @Environment(\.dismiss) private var dismiss
    let item: CatalogItem
    let isCollected: Bool
    let isWanted: Bool
    let toggleCollected: () -> Void
    let toggleWanted: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    AsyncImage(url: URL(string: item.img)) { phase in
                        switch phase {
                        case .success(let image): image.resizable().scaledToFit()
                        default: Image(systemName: "photo").font(.largeTitle).foregroundColor(UsagiTheme.mutedText)
                        }
                    }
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
