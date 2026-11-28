# 0005: Reading-position store

Date: 2026-10-31, amended 2026-11-01 (recorded 2026-11-28 from code comments).
Status: accepted. Details: [remember notes](../features/remember/NOTES.md).

## Decisions

- **One app-wide store, keyed by resolved file path**, persisted as one JSON file with
  debounced writes and a flush on `willTerminate`. No bookmarks, so a moved file starts
  fresh.
- **`ReadingPosition` is free of PDFKit** so it stays `Sendable` and testable.
- **`fileSize` detects a replaced file.** A mismatch skips restore; nil means unknown.
  Size is read with `FileManager.attributesOfItem`, not `URL.resourceValues`, because
  URL caches resource values and they go stale.
- **No saves before restore.** A key whose restore has not started this session is not
  overwritten, so the freshly opened page-0 state cannot clobber a saved position.
  Regression test: `savesAreIgnoredBeforeRestoreOverwritesExistingEntry`.
- **Decode per entry** (`LenientPosition`), so one malformed record does not discard the
  rest (issue #7).
- **Match display modes against known cases.** `PDFDisplayMode` is an imported C enum:
  `init(rawValue:)` never fails, and an out-of-range value makes PDFView raise
  `NSRangeException` (issue #5). The raw `Int` storage is tracked in
  [#12](https://github.com/ContractorKeith/pdviewer/issues/12).
- **Restore retries once after 250 ms** if the PDFView is not attached yet. Tracked as an
  excuse in [#11](https://github.com/ContractorKeith/pdviewer/issues/11).
