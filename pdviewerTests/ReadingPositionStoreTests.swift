import PDFKit
import Testing
@testable import pdviewer

@MainActor
struct ReadingPositionStoreTests {
    private func makePaths(fileBytes: Int = 100) throws -> (store: URL, pdf: URL) {
        let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let pdf = dir.appending(path: "doc.pdf")
        try Data(count: fileBytes).write(to: pdf)
        return (dir.appending(path: "sub/positions.json"), pdf)
    }

    private final class Clock {
        var now = Date(timeIntervalSince1970: 1_800_000_000)
    }

    private func stored(at url: URL) throws -> [String: ReadingPosition] {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode([String: ReadingPosition].self, from: Data(contentsOf: url))
    }

    private func makeController(pages: Int = 10) -> (ReaderController, PDFView) {
        let view = PDFView(frame: NSRect(x: 0, y: 0, width: 600, height: 800))
        view.document = PDFDocument(data: TestPDF.make(pages: pages))
        let controller = ReaderController()
        controller.attach(view)
        return (controller, view)
    }

    @Test func roundTripRestoresPageAndZoom() throws {
        let paths = try makePaths()
        let (c1, _) = makeController()
        c1.goToPage(index: 6)
        c1.setScale(1.75)
        let store = ReadingPositionStore(fileURL: paths.store)
        store.save(for: paths.pdf, from: c1)
        store.flush()

        let (c2, _) = makeController()
        ReadingPositionStore(fileURL: paths.store).restore(for: paths.pdf, into: c2)
        #expect(c2.currentPageIndex == 6)
        #expect(c2.autoScales == false)
        #expect(abs(c2.scaleFactor - 1.75) < 0.01)
    }

    @Test func pageBeyondCountSkipsRestore() throws {
        let paths = try makePaths()
        let (c1, _) = makeController(pages: 10)
        c1.goToPage(index: 8)
        let store = ReadingPositionStore(fileURL: paths.store)
        store.save(for: paths.pdf, from: c1)
        store.flush()

        let (c2, _) = makeController(pages: 3)
        ReadingPositionStore(fileURL: paths.store).restore(for: paths.pdf, into: c2)
        #expect(c2.currentPageIndex == 0)
    }

    @Test func fileSizeMismatchSkipsRestore() throws {
        let paths = try makePaths(fileBytes: 100)
        let (c1, _) = makeController()
        c1.goToPage(index: 4)
        let store = ReadingPositionStore(fileURL: paths.store)
        store.save(for: paths.pdf, from: c1)
        store.flush()
        try Data(count: 250).write(to: paths.pdf)

        let (c2, _) = makeController()
        ReadingPositionStore(fileURL: paths.store).restore(for: paths.pdf, into: c2)
        #expect(c2.currentPageIndex == 0)
    }

    @Test func corruptFileStartsEmpty() throws {
        let paths = try makePaths()
        try FileManager.default.createDirectory(
            at: paths.store.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("{ not json".utf8).write(to: paths.store)
        let store = ReadingPositionStore(fileURL: paths.store)

        let (reader, _) = makeController()
        reader.goToPage(index: 2)
        store.save(for: paths.pdf, from: reader)
        store.flush()
        #expect(try stored(at: paths.store)[ReadingPositionStore.key(for: paths.pdf)]?.pageIndex == 2)
    }

    @Test func evictsOldestBeyondCapacity() throws {
        let paths = try makePaths()
        let clock = Clock()
        let store = ReadingPositionStore(fileURL: paths.store, capacity: 3, now: { clock.now })
        let (reader, _) = makeController()
        let dir = paths.pdf.deletingLastPathComponent()
        let urls = (0..<5).map { dir.appending(path: "f\($0).pdf") }
        for url in urls {
            store.save(for: url, from: reader)
            clock.now += 1
        }
        store.flush()
        let keys = Set(try stored(at: paths.store).keys)
        #expect(keys == Set(urls[2...].map(ReadingPositionStore.key(for:))))
    }

    @Test func debounceCoalescesWrites() throws {
        let paths = try makePaths()
        let store = ReadingPositionStore(fileURL: paths.store, debounce: .seconds(60))
        let (reader, _) = makeController()
        store.save(for: paths.pdf, from: reader)
        reader.goToPage(index: 3)
        store.save(for: paths.pdf, from: reader)
        #expect(!FileManager.default.fileExists(atPath: paths.store.path))
        store.flush()
        #expect(try stored(at: paths.store)[ReadingPositionStore.key(for: paths.pdf)]?.pageIndex == 3)
        try FileManager.default.removeItem(at: paths.store)
        store.flush()
        #expect(!FileManager.default.fileExists(atPath: paths.store.path))
    }

    @Test func savesAreIgnoredBeforeRestoreOverwritesExistingEntry() throws {
        let paths = try makePaths()
        let (c1, _) = makeController()
        c1.goToPage(index: 5)
        let first = ReadingPositionStore(fileURL: paths.store)
        first.save(for: paths.pdf, from: c1)
        first.flush()

        let second = ReadingPositionStore(fileURL: paths.store)
        let (c2, _) = makeController()
        second.save(for: paths.pdf, from: c2)
        second.restore(for: paths.pdf, into: c2)
        #expect(c2.currentPageIndex == 5)
    }

    private func writeStore(_ json: String, to url: URL) throws {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(json.utf8).write(to: url)
    }

    private func entry(_ url: URL, page: Int, mode: String = "1", scale: String = "1.5") -> String {
        let key = ReadingPositionStore.key(for: url)
        return """
        "\(key)": {"pageIndex": \(page), "scaleFactor": \(scale), "autoScales": false,
          "displayMode": \(mode), "updatedAt": "2026-10-31T12:00:00Z"}
        """
    }

    @Test(arguments: ["-1", "4", "99", "\(Int.max)", "\"sideways\"", "null"])
    func unknownDisplayModeIsIgnored(_ mode: String) throws {
        let paths = try makePaths()
        try writeStore("{\(entry(paths.pdf, page: 3, mode: mode))}", to: paths.store)
        let (reader, view) = makeController()
        ReadingPositionStore(fileURL: paths.store).restore(for: paths.pdf, into: reader)
        #expect(view.displayMode == .singlePageContinuous)
        #expect(reader.currentPageIndex == 3)
    }

    @Test(arguments: ["2", "\"twoUp\""])
    func storedDisplayModeIsRestored(_ mode: String) throws {
        let paths = try makePaths()
        try writeStore("{\(entry(paths.pdf, page: 2, mode: mode))}", to: paths.store)
        let (reader, view) = makeController()
        ReadingPositionStore(fileURL: paths.store).restore(for: paths.pdf, into: reader)
        #expect(view.displayMode == .twoUp)
    }

    @Test func displayModeIsSavedByName() throws {
        let paths = try makePaths()
        let (reader, _) = makeController()
        reader.setDisplayMode(.twoUpContinuous)
        reader.refresh()
        let store = ReadingPositionStore(fileURL: paths.store)
        store.save(for: paths.pdf, from: reader)
        store.flush()
        #expect(try String(contentsOf: paths.store, encoding: .utf8).contains("\"twoUpContinuous\""))
    }

    @Test func restoreWaitsUntilThePDFViewIsAttached() throws {
        let paths = try makePaths()
        let (c1, _) = makeController()
        c1.goToPage(index: 7)
        let first = ReadingPositionStore(fileURL: paths.store)
        first.save(for: paths.pdf, from: c1)
        first.flush()

        let store = ReadingPositionStore(fileURL: paths.store)
        let late = ReaderController()
        store.restore(for: paths.pdf, into: late)
        let view = PDFView(frame: NSRect(x: 0, y: 0, width: 600, height: 800))
        view.document = PDFDocument(data: TestPDF.make(pages: 10))
        late.attach(view)
        store.save(for: paths.pdf, from: late)
        store.restore(for: paths.pdf, into: late)
        #expect(late.currentPageIndex == 7)
    }

    @Test func oneMalformedEntryKeepsTheOthers() throws {
        let paths = try makePaths()
        let other = paths.pdf.deletingLastPathComponent().appending(path: "other.pdf")
        let bad = "\"\(ReadingPositionStore.key(for: other))\": {\"pageIndex\": \"3\"}"
        try writeStore("{\(bad), \(entry(paths.pdf, page: 4))}", to: paths.store)
        let (reader, _) = makeController()
        ReadingPositionStore(fileURL: paths.store).restore(for: paths.pdf, into: reader)
        #expect(reader.currentPageIndex == 4)
    }
}
