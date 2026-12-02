import Foundation

struct ResponseContainer<T: Codable & Sendable>: Codable, Sendable {
    var contents: [T]
    let totalCount: Int
}
