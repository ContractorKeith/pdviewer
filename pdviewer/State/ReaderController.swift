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
        pdfView?.autoScales = true
    }

    func fitPage() {
        guard let view = pdfView else { return }
        let fallback = view.scaleFactorForSizeToFit
        guard let page = view.currentPage else { return setScale(fallback) }
        var size = page.bounds(for: view.displayBox).size
        if page.rotation % 180 != 0 { size = CGSize(width: size.height, height: size.width) }
        let margins = view.displaysPageBreaks ? view.pageBreakMargins : NSEdgeInsets()
        let available = CGSize(
            width: view.bounds.width - margins.left - margins.right,
            height: view.bounds.height - margins.top - margins.bottom
        )
        guard size.width > 0, size.height > 0, available.width > 0, available.height > 0 else {
            return setScale(fallback)
        }
        setScale(min(available.width / size.width, available.height / size.height))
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
