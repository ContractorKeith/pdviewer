import PDFKit
import SwiftUI

struct ReaderView: View {
    let data: Data
    let fileURL: URL?

    @State private var controller = ReaderController()
    @State private var document: PDFDocument?

    var body: some View {
        Group {
            if let document {
                reader(document)
            } else {
                Color.clear.frame(minWidth: 560, minHeight: 360)
            }
        }
        .task { if document == nil { document = PDFDocument(data: data) } }
    }

    private func reader(_ document: PDFDocument) -> some View {
        NavigationSplitView(columnVisibility: columnVisibility) {
            SidebarView(controller: controller)
                .navigationSplitViewColumnWidth(min: 160, ideal: 220, max: 400)
        } detail: {
            PDFKitView(document: document, controller: controller)
                .overlay(alignment: .top) {
                    if controller.isFindBarVisible {
                        FindBar(controller: controller)
                    }
                }
        }
        .frame(minWidth: 560, minHeight: 360)
        .toolbar { ReaderToolbar(controller: controller, fileURL: fileURL) }
        .sheet(isPresented: $controller.isGoToPagePresented) { GoToPageSheet(controller: controller) }
        .navigationSubtitle(pageSubtitle)
        .focusedSceneValue(\.readerController, controller)
        .onChange(of: controller.pageCount, initial: true) {
            ReadingPositionStore.shared.restore(for: fileURL, into: controller)
        }
        .onChange(of: controller.currentPageIndex) { savePosition() }
        .onChange(of: controller.scaleFactor) { savePosition() }
        .onChange(of: controller.displayMode) { savePosition() }
    }

    private var columnVisibility: Binding<NavigationSplitViewVisibility> {
        Binding(
            get: { controller.isSidebarVisible ? .all : .detailOnly },
            set: { controller.isSidebarVisible = $0 != .detailOnly }
        )
    }

    private var pageSubtitle: String {
        guard controller.pageCount > 0 else { return "" }
        return "Page \(controller.currentPageIndex + 1) of \(controller.pageCount)"
    }

    private func savePosition() {
        ReadingPositionStore.shared.save(for: fileURL, from: controller)
    }
}
