import SwiftUI

struct ContentDetailView: View {
    let content: Announcement
    @Environment(\.locale) private var locale
    var body: some View {
        ScrollView {
            Text(content.localizedTitle(in: locale.contentLanguage))
                .font(.title3)
                .bold()
                .frame(maxWidth: .infinity, alignment: .leading)
                .lineLimit(3)
                .padding()
            
            CategoryBadge(category: content.category)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading)
            
            Text(content.localizedDescription(in: locale.contentLanguage))
                .font(.body)
                .frame(maxWidth: .infinity, alignment: .leading)  // like the title; ScrollView centers by default (#131)
                .padding()
        }
    }
}

#Preview {
        NavigationStack {
            ContentDetailView(content: Announcement(id: "test-id",
                                                    titleJa: "【重要】サービスメンテナンスのお知らせ",
                                                    descriptionJa: """
平素よりXXXをご利用いただきありがとうございます。

下記の期間、サービスのメンテナンスを実施いたします。

【メンテナンス期間】
2023年5月1日（日） 12:00 〜 2023年5月1日（日） 18:00

メンテナンス期間中は、XXX の各機能がご利用いただけません。ご利用になる場合は、メンテナンス終了後に改めてお試しください。
お客様にはご迷惑をおかけいたしますが、何卒ご理解くださいますようお願い申し上げます。

何かご不明な点がございましたら、お気軽にお問い合わせください。今後とも、XXXをよろしくお願い申し上げます。

""",
                                                    updatedAt: Date(),
                                                    category: Category(id: "event", nameJa: "イベント")))
#if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
#endif
        }
        .environment(\.locale, Locale(identifier: "ja"))
}
