import PDFKit
import Testing
@testable import pdviewer

@MainActor
struct ReaderControllerTests {
    private func makeReader(pages: Int = 5) -> (ReaderController, PDFView) {
        let view = PDFView(frame: NSRect(x: 0, y: 0, width: 600, height: 800))
        view.minScaleFactor = ReaderController.minScaleFactor
        view.maxScaleFactor = ReaderController.maxScaleFactor
        view.document = PDFDocument(data: TestPDF.make(pages: pages))
        let controller = ReaderController()
        controller.attach(view)
        return (controller, view)
    }

    private func pageIndex(_ view: PDFView) -> Int? {
        view.currentPage.flatMap { view.document?.index(for: $0) }
    }

    @Test func mirrorsPageCount() {
        let (controller, _) = makeReader()
        #expect(controller.pageCount == 5)
    }

    @Test func goToPageClamps() {
        let (controller, view) = makeReader()
        controller.goToPage(index: 2)
        #expect(pageIndex(view) == 2)
        controller.goToPage(index: -10)
        #expect(pageIndex(view) == 0)
        controller.goToPage(index: 99)
        #expect(pageIndex(view) == 4)
        controller.refresh()
        #expect(controller.currentPageIndex == 4)
    }

    @Test(arguments: ["1", "5", " 1 ", " 5 "])
    func toolbarPageNumberAcceptsBoundaries(_ text: String) {
        let (controller, view) = makeReader()
        controller.goToPage(index: 2)
        controller.submitPageNumber(text)
        #expect(pageIndex(view) == Int(text.trimmingCharacters(in: .whitespaces))! - 1)
    }

    @Test(arguments: [String(Int.min), String(Int.max), "0", "-1", "6", "abc", "", "9223372036854775808",
                      "-9223372036854775809"])
    func toolbarPageNumberRejectsInvalidInput(_ text: String) {
        let (controller, view) = makeReader()
        controller.goToPage(index: 2)
        controller.submitPageNumber(text)
        controller.refresh()
        #expect(pageIndex(view) == 2)
        #expect(controller.currentPageIndex == 2)
    }

    @Test func toolbarPageNumberWithoutDocumentIsIgnored() {
        let controller = ReaderController()
        controller.submitPageNumber("1")
        #expect(controller.pageCount == 0)
        #expect(controller.currentPageIndex == 0)
    }

    @Test func setScaleClamps() {
        let (controller, view) = makeReader()
        controller.setScale(100)
        #expect(view.scaleFactor == ReaderController.maxScaleFactor)
        controller.setScale(0.001)
        #expect(view.scaleFactor == ReaderController.minScaleFactor)
    }

    @Test func zoomStepsAreConsistent() {
        let (controller, view) = makeReader()
        controller.setScale(1)
        controller.zoomIn()
        #expect(abs(view.scaleFactor - 1.25) < 0.001)
        controller.zoomOut()
        #expect(abs(view.scaleFactor - 1) < 0.001)
    }

    @Test func mirrorsDisplayMode() {
        let (controller, _) = makeReader()
        controller.setDisplayMode(.twoUp)
        controller.refresh()
        #expect(controller.displayMode == .twoUp)
    }

    @Test func actualSizeDisablesAutoScale() {
        let (controller, _) = makeReader()
        controller.actualSize()
        controller.refresh()
        #expect(controller.scaleFactor == 1)
        #expect(controller.zoomPercent == 100)
        #expect(controller.autoScales == false)
    }

    @Test func fitWidthEnablesAutoScale() {
        let (controller, _) = makeReader()
        controller.actualSize()
        controller.fitWidth()
        controller.refresh()
        #expect(controller.autoScales)
    }

    @Test func attachKeepsAutoScales() {
        let view = PDFView(frame: .zero)
        view.document = PDFDocument(data: TestPDF.make(pages: 2))
        view.minScaleFactor = ReaderController.minScaleFactor
        view.maxScaleFactor = ReaderController.maxScaleFactor
        view.autoScales = true
        let controller = ReaderController()
        controller.attach(view)
        view.frame = NSRect(x: 0, y: 0, width: 600, height: 800)
        controller.refresh()
        #expect(controller.autoScales)
        #expect(view.scaleFactor > ReaderController.minScaleFactor)
    }

    @Test func fitPageSetsFixedScale() {
        let (controller, view) = makeReader()
        controller.fitPage()
        #expect(view.autoScales == false)
        #expect(view.scaleFactor >= ReaderController.minScaleFactor)
    }

    @Test func fitWidthFitsLargeSheets() {
        let doc = PDFDocument()
        let page = PDFPage()
        page.setBounds(NSRect(x: 0, y: 0, width: 3456, height: 2592), for: .mediaBox)
        doc.insert(page, at: 0)
        let view = PDFView(frame: .zero)
        view.document = doc
        view.minScaleFactor = ReaderController.minScaleFactor
        view.maxScaleFactor = ReaderController.maxScaleFactor
        view.autoScales = true
        let controller = ReaderController()
        controller.attach(view)
        view.frame = NSRect(x: 0, y: 0, width: 650, height: 450)
        view.layoutDocumentView()
        controller.fitWidth()
        #expect(view.autoScales)
        #expect(3456 * view.scaleFactor <= 650)
    }

    @Test(arguments: [PDFDisplayMode.singlePage, .singlePageContinuous, .twoUp, .twoUpContinuous],
          [CGSize(width: 612, height: 792), CGSize(width: 792, height: 612)])
    func fitWidthFillsWidthInEveryMode(mode: PDFDisplayMode, pageSize: CGSize) {
        let doc = PDFDocument()
        for i in 0..<4 {
            let page = PDFPage()
            page.setBounds(NSRect(origin: .zero, size: pageSize), for: .mediaBox)
            doc.insert(page, at: i)
        }
        let view = PDFView(frame: .zero)
        view.document = doc
        view.minScaleFactor = ReaderController.minScaleFactor
        view.maxScaleFactor = ReaderController.maxScaleFactor
        view.displaysPageBreaks = true
        view.pageBreakMargins = NSEdgeInsets(top: 8, left: 8, bottom: 8, right: 8)
        view.displayMode = mode
        let controller = ReaderController()
        controller.attach(view)
        view.frame = NSRect(x: 0, y: 0, width: 600, height: 500)
        view.layoutDocumentView()
        controller.fitWidth()
        view.layoutDocumentView()
        let across: CGFloat = mode == .twoUp || mode == .twoUpContinuous ? 2 : 1
        let shown = pageSize.width * view.scaleFactor * across
        #expect(abs(shown - 584) < 10, "mode \(mode.rawValue): \(shown) pt shown in 584 pt")
    }
}
