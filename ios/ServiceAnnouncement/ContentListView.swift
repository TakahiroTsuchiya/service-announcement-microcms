import SwiftUI

struct ContentListView: View {
    @Environment(Model.self) private var model
    @Environment(\.locale) private var locale
    @Environment(\.scenePhase) private var scenePhase
    
    @State private var showsFilter = false

    @State var selectedContent: Announcement?
    
    var body: some View {
        NavigationSplitView(sidebar: {
            List(selection: $selectedContent) {
                if let contentsResponse = model.contentsResponse {
                    let announcements = model.visibleAnnouncements
                    ForEach(announcements) { content in
                        NavigationLink(value: content, label: {
                            VStack(alignment: .leading) {
                                HStack {
                                    CategoryBadge(category: content.category)

                                    Text(content.displayDate, format: .dateTime)
                                        .foregroundStyle(.gray)
                                        .font(.caption)
                                        .bold()

                                    if content.isPinned == true {
                                        Label("固定", systemImage: "pin.fill")
                                            .labelStyle(.iconOnly)
                                            .font(.caption)
                                            .foregroundStyle(.orange)
                                    }
                                }
                                Text(content.localizedTitle(in: locale.contentLanguage))
                                    .lineLimit(1)
                            }
                        })
                        .onAppear {
                            if content == announcements.last,
                               contentsResponse.totalCount != contentsResponse.contents.count {
                                Task {
                                    await model.fetchNextNews()
                                }
                            }
                        }
                    }
                }
            }
            #if DEBUG
            .safeAreaInset(edge: .bottom) { fetchInfo }
            #endif
            .refreshable { await model.fetchFirstContents() }
            .overlay { statusView }
            .navigationTitle(Text("microCMS for お知らせ"))
            .toolbar {
                ToolbarItem {
                    Button {
                        showsFilter = true
                    } label: {
                        Label("フィルター", systemImage: model.isFilteredByCategory ?  "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                    }
                }
            }
        }, detail: {
            // Two columns (iPad, Mac, an open iPhone Duo): say what goes here until a row is chosen (#118).
            if let selectedContent {
                ContentDetailView(content: selectedContent)
            } else {
                ContentUnavailableView("お知らせを選んでください", systemImage: "megaphone")
            }
        })
        .task {
            await model.fetchFirstContents()
        }
        .onChange(of: scenePhase) { _, phase in
            // Back in the foreground: pick up CMS changes, also after a failed first load (#86).
            // A call while the launch fetch runs is a no-op (see fetchFirstContents).
            if phase == .active {
                Task { await model.fetchFirstContents() }
            }
        }
        .sheet(isPresented: $showsFilter) {
            CategoryFilterView(
                categories: model.visibleCategories,
                selectedIDs: model.filteredCategoryIDs,
                onCommit: { selected in
                    Task {
                        model.filteredCategoryIDs = selected
                        await model.fetchFilteredNews()
                    }
                }
            )
            #if os(macOS)
            .frame(width: 320, height: 320)
            #endif
        }
    }
    
    /// Build and last fetch time, for screen recordings of CMS changes (#10). Debug builds only.
    var fetchInfo: some View {
        let info = Bundle.main.infoDictionary
        let version = "\(info?["CFBundleShortVersionString"] ?? "?") (\(info?["CFBundleVersion"] ?? "?"))"
        return HStack {
            Text(verbatim: "v\(version)")
            Spacer()
            if let date = model.lastFetchedAt {
                Text(date, format: .dateTime.hour().minute().second())
            }
        }
        .font(.caption.monospacedDigit())
        .foregroundStyle(.secondary)
        .padding(.horizontal)
        .padding(.vertical, 4)
        .background(.bar)
    }

    @ViewBuilder var statusView: some View {
        switch model.listState {
        case .loading:
            ProgressView()
        case .failed:
            VStack(spacing: 12) {
                Label("お知らせを取得できませんでした", systemImage: "wifi.exclamationmark")
                    .foregroundStyle(.secondary)
                Button("再読み込み") {
                    Task { await model.fetchFirstContents() }
                }
                .buttonStyle(.bordered)
            }
        case .empty:
            Text("お知らせはありません")
                .foregroundStyle(.secondary)
        case .loaded:
            EmptyView()
        }
    }
}

#Preview {
    let model = Model()
    model.contentsResponse = .init(contents: (0..<10).map { index in
        Announcement(id: "\(index)", titleJa: "タイトル\(index)", descriptionJa: "内容\(index)",
                     updatedAt: Date(), category: Category(id: "event", nameJa: "イベント"))
    }, totalCount: 10)
    model.categoriesResponse = .init(contents: [Category(id: "event", nameJa: "イベント", isVisible: true)], totalCount: 1)
    return ContentListView()
        .environment(model)
        .environment(\.locale, Locale(identifier: "ja"))
}

/// Category label used in the list and the detail view.
struct CategoryBadge: View {
    let category: Category
    @Environment(\.locale) private var locale

    var body: some View {
        Text(category.localizedName(in: locale.contentLanguage))
            .font(.caption)
            .bold()
            .padding(6)
            .frame(width: 90)
            .background(category.displayColor)
            .foregroundStyle(category.textColor)
            .clipShape(.rect(cornerRadius: 4))
    }
}

extension Category {
    var displayColor: Color {
        let rgb = backgroundRGB
        return Color(red: rgb.red, green: rgb.green, blue: rgb.blue)
    }

    var textColor: Color { usesWhiteText ? .white : .black }
}
