import Foundation

struct Announcement: Codable, Sendable {
    let id: String
    let titleJa: String
    let titleEn: String?
    let descriptionJa: String
    let descriptionEn: String?
    let titleEs: String?
    let descriptionEs: String?
    let updatedAt: Date
    /// Optional so hand-written fixtures without it still decode; microCMS always sends it for published content.
    let publishedAt: Date?
    let category: Category
    /// Pinned to the top of the list. Optional: unset or absent means not pinned.
    let isPinned: Bool?

    init(id: String, titleJa: String, titleEn: String? = nil, descriptionJa: String, descriptionEn: String? = nil,
         titleEs: String? = nil, descriptionEs: String? = nil,
         updatedAt: Date, publishedAt: Date? = nil, category: Category, isPinned: Bool? = nil) {
        self.id = id
        self.titleJa = titleJa
        self.titleEn = titleEn
        self.descriptionJa = descriptionJa
        self.descriptionEn = descriptionEn
        self.titleEs = titleEs
        self.descriptionEs = descriptionEs
        self.updatedAt = updatedAt
        self.publishedAt = publishedAt
        self.category = category
        self.isPinned = isPinned
    }
}

extension Announcement: Identifiable, Hashable { }

extension Announcement {
    /// The date to show: when it was published, not when it was last edited (editing a translation
    /// moved announcements to the top date-wise in the demo D recording).
    var displayDate: Date { publishedAt ?? updatedAt }
}

extension Announcement {
    func localizedTitle(in language: ContentLanguage) -> String {
        localized(ja: titleJa, en: titleEn, es: titleEs, in: language)
    }

    func localizedDescription(in language: ContentLanguage) -> String {
        localized(ja: descriptionJa, en: descriptionEn, es: descriptionEs, in: language)
    }
}

/// Languages the microCMS content has fields for (`…Ja`, `…En`, `…Es`). Japanese is required, the others optional.
/// To add a language: add a case, its fields to the schema and the entities, a parameter in `localized`,
/// a branch in `contentLanguage`, and its `Localizable.strings`.
enum ContentLanguage: Sendable {
    case ja, en, es
}

/// The requested language when its field is filled. Spanish falls back to English, then Japanese;
/// English falls back to Japanese (Spanish readers got English before #145, so they keep it until translated).
func localized(ja: String, en: String?, es: String?, in language: ContentLanguage) -> String {
    func filled(_ text: String?) -> String? { text.flatMap { $0.isEmpty ? nil : $0 } }
    return switch language {
    case .ja: ja
    case .en: filled(en) ?? ja
    case .es: filled(es) ?? filled(en) ?? ja
    }
}

extension Locale {
    /// Drives content language. On iOS this is the app's resolved localization, so it matches the UI strings.
    var contentLanguage: ContentLanguage {
        switch language.languageCode {
        case .english: .en
        case .spanish: .es
        default: .ja
        }
    }
}
