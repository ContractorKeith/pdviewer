import SwiftUI

@main
struct PdviewerApp: App {
    var body: some Scene {
        DocumentGroup(viewing: PDFFileDocument.self) { config in
            ReaderView(data: config.document.data, fileURL: config.fileURL)
        }
        .commands {
            ReaderCommands()
        }
    }
}
