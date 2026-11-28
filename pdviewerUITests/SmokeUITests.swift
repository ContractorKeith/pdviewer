import PDFKit
import XCTest

final class SmokeUITests: XCTestCase {
    private var app: XCUIApplication!

    @MainActor
    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    @MainActor
    private func launch(_ pdf: URL) {
        app.launchArguments = ["-ApplePersistenceIgnoreState", "YES", pdf.path]
        app.launch()
    }

    @MainActor
    func testRemembersPageAcrossRelaunch() throws {
        let pdf = try Self.writeFixture(named: "remember.pdf")
        launch(pdf)
        let window = app.windows.firstMatch
        XCTAssertTrue(window.waitForExistence(timeout: 15), "document window did not appear")
        app.typeKey(.downArrow, modifierFlags: .command)
        XCTAssertTrue(window.title.contains("Page 5 of 5")
                      || app.staticTexts["Page 5 of 5"].waitForExistence(timeout: 5), "title was \(window.title)")
        app.typeKey("q", modifierFlags: .command)
        XCTAssertTrue(app.wait(for: .notRunning, timeout: 10), "app did not quit")

        launch(pdf)
        XCTAssertTrue(app.windows.firstMatch.waitForExistence(timeout: 15), "window did not reopen")
        let restored = NSPredicate(format: "title CONTAINS 'Page 5 of 5'")
        let wait = XCTNSPredicateExpectation(predicate: restored, object: app.windows.firstMatch)
        XCTAssertEqual(XCTWaiter.wait(for: [wait], timeout: 10), .completed,
                       "position not restored: \(app.windows.firstMatch.title)")
    }

    @MainActor
    func testOpensAndRendersPDF() throws {
        launch(try Self.writeFixture(named: "smoke.pdf"))
        let window = app.windows.firstMatch
        XCTAssertTrue(window.waitForExistence(timeout: 15), "document window did not appear")
        XCTAssertTrue(window.title.hasPrefix("smoke.pdf"), "title was \(window.title)")
        XCTAssertTrue(app.staticTexts["Page 1 of 5"].waitForExistence(timeout: 10)
                      || window.title.contains("Page 1 of 5"))
        save(window.screenshot(), name: "smoke-thumbnails")

        app.menuBars.menuItems["Show Outline"].click()
        XCTAssertTrue(app.staticTexts["Chapter 2"].waitForExistence(timeout: 5), "outline did not show")
        save(window.screenshot(), name: "smoke-outline")

        app.typeKey("f", modifierFlags: .command)
        app.typeText("gamma")
        XCTAssertTrue(app.staticTexts["1 of 5"].waitForExistence(timeout: 10), "search found nothing")
        save(window.screenshot(), name: "smoke-find")

        app.typeKey(.escape, modifierFlags: [])
        app.menuBars.menuItems["Invert Colors"].click()
        save(window.screenshot(), name: "smoke-invert")
        app.menuBars.menuItems["Invert Colors"].click()

        XCTAssertFalse(window.title.contains("Locked"), "document should not be locked: \(window.title)")
    }

    private func save(_ shot: XCUIScreenshot, name: String) {
        let attachment = XCTAttachment(screenshot: shot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let dir = ProcessInfo.processInfo.environment["PDVIEWER_SHOTS"] {
            let url = URL(fileURLWithPath: dir).appendingPathComponent("\(name).png")
            do { try shot.pngRepresentation.write(to: url) } catch { NSLog("screenshot: \(error)") }
        }
    }

    private static func writeFixture(named name: String) throws -> URL {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let dir = home.appending(path: "Library/Containers/com.contractorkeith.pdviewer/Data/Documents")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appending(path: name)

        let doc = TextPDF.make(pages: (1...5).map { i in
            "Chapter \(i)\n\nalpha beta gamma delta. Page \(i) of the smoke test."
        })
        let root = PDFOutline()
        for i in 0..<5 {
            let item = PDFOutline()
            item.label = "Chapter \(i + 1)"
            if let page = doc.page(at: i) { item.destination = PDFDestination(page: page, at: CGPoint(x: 0, y: 792)) }
            root.insertChild(item, at: i)
        }
        doc.outlineRoot = root
        guard doc.write(to: url) else { throw CocoaError(.fileWriteUnknown) }
        return url
    }
}
