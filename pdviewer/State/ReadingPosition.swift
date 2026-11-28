import Foundation

struct ReadingPosition: Codable, Equatable, Sendable {
    var pageIndex: Int
    var scaleFactor: Double
    var autoScales: Bool
    var displayMode: Int
    var fileSize: Int64?
    var updatedAt: Date
}
