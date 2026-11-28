import Observation
import PDFKit

enum SidebarMode: String, CaseIterable, Identifiable {
    case thumbnails, outline
    var id: String { rawValue }
}

@MainActor
@Observable
final class ReaderController {
    private(set) weak var pdfView: PDFView?

    private(set) var currentPageIndex = 0
    private(set) var pageCount = 0
    private(set) var scaleFactor: CGFloat = 1
    private(set) var autoScales = true
    private(set) var displayMode: PDFDisplayMode = .singlePageContinuous

    var isSidebarVisible = true
    var sidebarMode: SidebarMode = .thumbnails
    var isFindBarVisible = false
    var isGoToPagePresented = false

    let search = SearchController()
    let history = NavigationHistory()

    @ObservationIgnored private var observers: [NSObjectProtocol] = []

    func attach(_ view: PDFView) {
        detach()
        pdfView = view
        let center = NotificationCenter.default
        let names: [Notification.Name] = [
            .PDFViewPageChanged, .PDFViewScaleChanged, .PDFViewDocumentChanged, .PDFViewDisplayModeChanged
        ]
        observers = names.map { name in
            center.addObserver(forName: name, object: view, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.refresh() }
            }
        }
        search.attach(view)
        history.attach(view)
        refresh()
    }

    func detach() {
        observers.forEach { NotificationCenter.default.removeObserver($0) }
        observers.removeAll()
        search.detach()
        history.detach()
        pdfView = nil
    }

    func refresh() {
        guard let view = pdfView else { return }
        pageCount = view.document?.pageCount ?? 0
        if let page = view.currentPage, let index = view.document?.index(for: page) {
            currentPageIndex = index
        }
        scaleFactor = view.scaleFactor
        autoScales = view.autoScales
        displayMode = view.displayMode
    }

    var canGoToNextPage: Bool { pdfView?.canGoToNextPage ?? false }
    var canGoToPreviousPage: Bool { pdfView?.canGoToPreviousPage ?? false }

    func nextPage() { pdfView?.goToNextPage(nil) }
    func previousPage() { pdfView?.goToPreviousPage(nil) }
    func firstPage() { pdfView?.goToFirstPage(nil) }
    func lastPage() { pdfView?.goToLastPage(nil) }

    func goToPage(index: Int) {
        guard let view = pdfView, let doc = view.document, doc.pageCount > 0 else { return }
        let clamped = min(max(index, 0), doc.pageCount - 1)
        if let page = doc.page(at: clamped) { view.go(to: page) }
    }

    func submitPageNumber(_ text: String) {
        guard let number = Int(text.trimmingCharacters(in: .whitespaces)),
              number >= 1, number <= pageCount else { return }
        goToPage(index: number - 1)
    }

    static let minScaleFactor: CGFloat = 0.1
    static let maxScaleFactor: CGFloat = 8
    private static let zoomStep: CGFloat = 1.25

    var zoomPercent: Int { Int((scaleFactor * 100).rounded()) }

    func zoomIn() { setScale((pdfView?.scaleFactor ?? 1) * Self.zoomStep) }
    func zoomOut() { setScale((pdfView?.scaleFactor ?? 1) / Self.zoomStep) }

    func actualSize() { setScale(1) }

    func fitWidth() {
        guard let view = pdfView else { return }
        guard !Self.continuousModes.contains(view.displayMode),
              let page = view.currentPage else {
            view.autoScales = true
            return
        }
        let across: CGFloat = view.displayMode == .twoUp ? 2 : 1
        let width = Self.displayedSize(of: page, in: view).width * across
        let available = Self.availableSize(in: view).width
        guard width > 0, available > 0 else {
            view.autoScales = true
            return
        }
        setScale(available / width)
    }

    func fitPage() {
        guard let view = pdfView else { return }
        let fallback = view.scaleFactorForSizeToFit
        guard let page = view.currentPage else { return setScale(fallback) }
        let size = Self.displayedSize(of: page, in: view)
        let available = Self.availableSize(in: view)
        guard size.width > 0, size.height > 0, available.width > 0, available.height > 0 else {
            return setScale(fallback)
        }
        setScale(min(available.width / size.width, available.height / size.height))
    }

    private static let continuousModes: Set<PDFDisplayMode> = [.singlePageContinuous, .twoUpContinuous]

    private static func displayedSize(of page: PDFPage, in view: PDFView) -> CGSize {
        let size = page.bounds(for: view.displayBox).size
        return page.rotation % 180 == 0 ? size : CGSize(width: size.height, height: size.width)
    }

    private static func availableSize(in view: PDFView) -> CGSize {
        let margins = view.displaysPageBreaks ? view.pageBreakMargins : NSEdgeInsets()
        return CGSize(
            width: view.bounds.width - margins.left - margins.right,
            height: view.bounds.height - margins.top - margins.bottom
        )
    }

    func setScale(_ scale: CGFloat) {
        guard let view = pdfView else { return }
        view.autoScales = false
        view.scaleFactor = min(max(scale, Self.minScaleFactor), Self.maxScaleFactor)
    }

    func setDisplayMode(_ mode: PDFDisplayMode) {
        pdfView?.displayMode = mode
    }

    func print() {
        pdfView?.print(with: NSPrintInfo.shared, autoRotate: true)
    }
}
