import PDFKit

enum DisplayModeOption: String, CaseIterable, Identifiable, Codable {
    case single, singleContinuous, twoUp, twoUpContinuous

    var id: Self { self }

    static func option(for mode: PDFDisplayMode) -> DisplayModeOption {
        allCases.first { $0.mode == mode } ?? .singleContinuous
    }

    init?(legacyRawValue: Int) {
        guard let option = Self.allCases.first(where: { $0.mode.rawValue == legacyRawValue }) else { return nil }
        self = option
    }

    var mode: PDFDisplayMode {
        switch self {
        case .single: .singlePage
        case .singleContinuous: .singlePageContinuous
        case .twoUp: .twoUp
        case .twoUpContinuous: .twoUpContinuous
        }
    }

    var title: String {
        switch self {
        case .single: "Single Page"
        case .singleContinuous: "Single Page Continuous"
        case .twoUp: "Two Pages"
        case .twoUpContinuous: "Two Pages Continuous"
        }
    }

    var symbol: String {
        switch self {
        case .single: "doc"
        case .singleContinuous: "doc.text"
        case .twoUp: "book"
        case .twoUpContinuous: "book.pages"
        }
    }
}
