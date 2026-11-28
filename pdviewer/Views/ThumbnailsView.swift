import PDFKit
import SwiftUI

struct ThumbnailsView: NSViewRepresentable {
    let controller: ReaderController

    func makeNSView(context: Context) -> PDFThumbnailView {
        let view = PDFThumbnailView()
        view.thumbnailSize = CGSize(width: 120, height: 160)
        view.backgroundColor = .clear
        view.pdfView = controller.pdfView
        return view
    }

    func updateNSView(_ view: PDFThumbnailView, context: Context) {
        if view.pdfView !== controller.pdfView { view.pdfView = controller.pdfView }
    }
}
