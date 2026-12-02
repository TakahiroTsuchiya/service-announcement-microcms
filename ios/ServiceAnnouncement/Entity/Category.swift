import Foundation

struct Category: Codable, Sendable {
    let id: String
    let nameJa: String
    let nameEn: String?
    let nameEs: String?
    /// "#RRGGBB" (validated by the microCMS field pattern).
    let color: String?
    let sortOrder: Int?
    let isVisible: Bool?

    init(id: String, nameJa: String, nameEn: String? = nil, nameEs: String? = nil, color: String? = nil, sortOrder: Int? = nil, isVisible: Bool? = nil) {
        self.id = id
        self.nameJa = nameJa
        self.nameEn = nameEn
        self.nameEs = nameEs
        self.color = color
        self.sortOrder = sortOrder
        self.isVisible = isVisible
    }
}

extension Category: Identifiable, Hashable { }

extension Category {
    func localizedName(in language: ContentLanguage) -> String {
        localized(ja: nameJa, en: nameEn, es: nameEs, in: language)
    }
}

struct RGB: Equatable {
    var red: Double
    var green: Double
    var blue: Double
}

extension Category {
    /// Used when `color` is missing or not exactly "#RRGGBB".
    static let fallbackRGB = RGB(red: 0, green: 0.478, blue: 1)

    /// Badge background from the CMS `color` field.
    var backgroundRGB: RGB {
        // \z, not $: `$` would also accept a trailing newline.
        guard let color, color.range(of: "^#[0-9A-Fa-f]{6}\\z", options: .regularExpression) != nil,
              let rgb = UInt32(color.dropFirst(), radix: 16) else { return Category.fallbackRGB }
        return RGB(red: Double(rgb >> 16 & 0xFF) / 255,
                   green: Double(rgb >> 8 & 0xFF) / 255,
                   blue: Double(rgb & 0xFF) / 255)
    }

    /// White text when its WCAG 2.x contrast ratio against the background is at least 4.5, otherwise black.
    var usesWhiteText: Bool {
        func linear(_ c: Double) -> Double { c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
        let c = backgroundRGB
        let luminance = 0.2126 * linear(c.red) + 0.7152 * linear(c.green) + 0.0722 * linear(c.blue)
        return 1.05 / (luminance + 0.05) >= 4.5
    }
}
