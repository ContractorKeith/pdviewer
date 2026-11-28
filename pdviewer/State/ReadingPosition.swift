import Foundation

struct ReadingPosition: Codable, Equatable, Sendable {
    var pageIndex: Int
    var scaleFactor: Double
    var autoScales: Bool
    var displayMode: DisplayModeOption?
    var fileSize: Int64?
    var updatedAt: Date

    init(pageIndex: Int, scaleFactor: Double, autoScales: Bool, displayMode: DisplayModeOption?,
         fileSize: Int64?, updatedAt: Date) {
        self.pageIndex = pageIndex
        self.scaleFactor = scaleFactor
        self.autoScales = autoScales
        self.displayMode = displayMode
        self.fileSize = fileSize
        self.updatedAt = updatedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        pageIndex = try container.decode(Int.self, forKey: .pageIndex)
        scaleFactor = try container.decode(Double.self, forKey: .scaleFactor)
        autoScales = try container.decode(Bool.self, forKey: .autoScales)
        fileSize = try container.decodeIfPresent(Int64.self, forKey: .fileSize)
        updatedAt = try container.decode(Date.self, forKey: .updatedAt)
        if let option = try? container.decode(DisplayModeOption.self, forKey: .displayMode) {
            displayMode = option
        } else if let legacy = try? container.decode(Int.self, forKey: .displayMode) {
            displayMode = DisplayModeOption(legacyRawValue: legacy)
        } else {
            displayMode = nil
        }
    }
}
