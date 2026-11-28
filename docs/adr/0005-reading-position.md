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
- **Display mode is stored by name** (#12). It's a `DisplayModeOption` with string raw
  values. Never pass a stored raw `PDFDisplayMode` to PDFKit: the type is an imported C
  enum, `init(rawValue:)` never fails, and an out-of-range value makes PDFView raise
  `NSRangeException` (#5). Old files stored integers; those still decode through
  `DisplayModeOption(legacyRawValue:)`, and unknown values become nil and are ignored.
- **Restore runs when the reader is ready, not on a timer** (#11). `ReaderView` calls
  `restore` from `.onChange(of: controller.pageCount, initial: true)`, and `restore`
  returns without effect until a PDFView with pages is attached. Saves stay blocked
  until then by the no-saves-before-restore rule above. Tests:
  `restoreWaitsUntilThePDFViewIsAttached`, and the UI test
  `testRemembersPageAcrossRelaunch`.
- **The clock is injected** (`now:`), so eviction tests step time rather than sleep (#15).
