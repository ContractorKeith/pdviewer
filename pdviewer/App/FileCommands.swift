import SwiftUI

struct FileCommands: Commands {
    @FocusedValue(\.readerController) private var reader

    var body: some Commands {
        CommandGroup(replacing: .printItem) {
            Button("Print…") { reader?.print() }
                .keyboardShortcut("p", modifiers: .command)
                .disabled(reader == nil)
        }
    }
}
