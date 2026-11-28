import SwiftUI

struct ReaderCommands: Commands {
    var body: some Commands {
        FileCommands()
        ViewCommands()
        GoCommands()
        FindCommands()
    }
}

extension FocusedValues {
    @Entry var readerController: ReaderController?
}
