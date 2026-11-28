import SwiftUI

@main
struct PdviewerApp: App {
    var body: some Scene {
        DocumentGroup(viewing: PDFFileDocument.self) { config in
            ReaderView(document: config.document.pdf, fileURL: config.fileURL)
        }
        .commands {
            ReaderCommands()
        }
    }
}
