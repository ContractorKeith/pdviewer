# 0004: Streaming find

Date: 2026-10-31 (recorded 2026-11-28 from code comments). Status: accepted.

## Decisions

- **`PDFDocument.beginFindString` + `PDFDocumentDelegate`**, not `findString` on a
  background task. PDFKit scans pages off the main thread and calls back on main per
  match, so results stream in on a 4000-page file, no non-Sendable PDFKit objects cross
  actors, and `cancelFindString()` cancels cleanly when the query changes.
- **Count outstanding scans** (`SearchController.pendingScans`). Measured: PDFKit posts
  exactly one end event per scan, cancelled or not. A scan cancelled mid-flight posts it
  synchronously inside `cancelFindString()`. A scan that finished on its own posts it
  asynchronously, and it can land after the next scan has started. Only the last
  outstanding end event ends the current scan. Regression test:
  `SearchControllerTests.rapidQueryChangeKeepsAllMatches`.
- **Delegate proxy.** `PDFDocumentDelegate` needs an `NSObject`, so a private
  `DelegateProxy` holds it, keeping NSObject out of the `@Observable` class. PDFKit
  delivers find callbacks on the main thread, so the proxy is `@MainActor` with a
  `@preconcurrency` conformance, which asserts at runtime if that ever changes.
- **Batched highlights.** Results stream in; `highlightedSelections` is rebuilt at most
  every 150 ms, so a common word in a huge document does not rebuild the list per match.
- **Debounce typing by 200 ms.** `search(for:)` (Use Selection for Find) skips it.
- **Focus requests are a counter** (`focusRequest`). The find bar refocuses on each
  change, so asking twice works.
- **Reopen restores, refocus only focuses** (issue #1). Done, Escape, and Hide Find Bar
  all close through `clear()`, which keeps the query. `requestFocus()` rescans only if
  results were cleared.
- **No straggler filter** (#10). Every new scan first calls `cancelFindString()`.
  Measured on macOS 26: after the cancel, no match from the old scan reaches the
  delegate, even with a different delegate installed. So results are exactly what
  PDFKit finds, and the text re-match (with its NFKC ligature workaround) is gone.
  PDFKit does not match across line breaks. Tests:
  `resultsAreExactlyWhatPDFKitFinds`, and `rapidQueryChangeKeepsAllMatches`, which
  checks every result is the current query.
