# 0002: Read-only document model

Date: 2026-10-31 (recorded 2026-11-28 from code comments). Status: accepted.
Extends [document architecture](../features/document-architecture/DECISION.md).

## Decisions

- **`DocumentGroup(viewing:)`.** Every window is one PDF. Open, Open Recent, tabs, and
  window restoration come from NSDocument with no AppKit glue (`pdviewerApp.swift`).
- **PDF is declared writable** (`PDFFileDocument.writableContentTypes = [.pdf]`), even
  though nothing edits. With no writable type, NSDocument marks the window "— Locked" as
  soon as a key equivalent validates the File menu. `SmokeUITests` asserts the title
  never contains "Locked".
- **Original bytes are kept** (`PDFFileDocument.data`). Save As and Duplicate write the
  file back unchanged, not PDFKit's re-serialization. `fileWrapper` is only reached
  through those menu items.
- **`init(data:)` exists for tests**, because `FileDocument.ReadConfiguration` has no
  public initializer.
- **The document holds bytes only** (#9). `PDFFileDocument` keeps `Data`, so it is
  `Sendable` without `@unchecked`. `init(data:)` still parses once to reject
  non-PDFs. `ReaderView` builds the `PDFDocument` on the main actor in `.task`, so a
  non-Sendable PDFKit object never crosses actors.
