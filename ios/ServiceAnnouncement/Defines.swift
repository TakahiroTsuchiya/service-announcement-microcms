import Foundation

enum AppError: Error {
    case invalidStatusCode
}

let microCMSJSONDecoder: JSONDecoder = {
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .custom({ decoder in
        let container = try decoder.singleValueContainer()
        let dateString = try container.decode(String.self)
        // microCMS trims trailing zeros of the fraction ("…41.95Z"), so whole seconds may arrive as "…41Z".
        // Value-type format styles are Sendable, unlike a shared ISO8601DateFormatter (Swift 6).
        if let date = (try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(dateString))
            ?? (try? Date.ISO8601FormatStyle().parse(dateString)) {
            return date
        }
        throw DecodingError.dataCorruptedError(in: container, debugDescription: "Cannot decode date string \(dateString)")
    })
    return decoder
}()

/// Values come from Info.plist, which Xcode fills from `Config/Secrets.xcconfig`.
/// See `Config/Secrets.example.xcconfig` and CLAUDE.md.
private func infoPlistValue(_ key: String) -> String {
    guard let value = Bundle.main.object(forInfoDictionaryKey: key) as? String,
          !value.isEmpty, !value.hasPrefix("your-") else {
        fatalError("\(key) is not set. Copy Config/Secrets.example.xcconfig to Config/Secrets.xcconfig and fill in your values.")
    }
    return value
}

let microCMSAPIKey = (key: "X-MICROCMS-API-KEY", value: infoPlistValue("MicroCMSAPIKey"))
let microCMSServiceDomain = infoPlistValue("MicroCMSServiceDomain")
