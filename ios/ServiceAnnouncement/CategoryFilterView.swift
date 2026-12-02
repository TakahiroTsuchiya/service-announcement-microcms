import SwiftUI

struct CategoryFilterView: View {
    let categories: [Category]
    /// Selected category IDs (compared by ID, so a renamed category stays checked).
    @State var selectedIDs: Set<String> = []
    let onCommit: (Set<String>) -> Void

    @Environment(\.dismiss) var dismissAction
    @Environment(\.locale) private var locale

    var body: some View {
        NavigationStack {
            Form {
                ForEach(categories) { (category: Category) in
                    let isSelected = selectedIDs.contains(category.id)
                    Button {
                        if isSelected {
                            selectedIDs.remove(category.id)
                        } else {
                            selectedIDs.insert(category.id)
                        }
                    } label: {
                        HStack {
                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(.blue)
                            Text(category.localizedName(in: locale.contentLanguage))
                        }
                    }
                    .buttonStyle(.plain)
                    .contentShape(Rectangle())
                    #if os(macOS)
                    .font(.system(size: 20))
                    .padding(8)
                    #endif
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismissAction()
                    } label: {
                        Text("キャンセル")
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        onCommit(selectedIDs.intersection(categories.map(\.id)))
                        dismissAction()
                    } label: {
                        Text("完了")
                            .bold()
                    }
                }
            }
        }
    }
}

#Preview {
        let previewCategories = [
            Category(id: "event", nameJa: "イベント"),
            Category(id: "service-disruption", nameJa: "障害情報"),
            Category(id: "release", nameJa: "更新情報"),
            Category(id: "maintenance", nameJa: "メンテナンス"),
        ]
        CategoryFilterView(categories: previewCategories, onCommit: { _ in }).environment(\.locale, Locale(identifier: "ja"))
}
