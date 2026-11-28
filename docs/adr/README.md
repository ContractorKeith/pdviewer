# Architecture decision records

The code carries no comments (see [0001](0001-no-code-comments.md)). When a line of code
needs a "why", the why lives here, grouped by area. Add to the matching record, or start
a new numbered one, in the same PR as the code.

| ADR | Area |
| --- | --- |
| [0001](0001-no-code-comments.md) | No code comments, and the lint ratchet that enforces it |
| [0002](0002-document-model.md) | Read-only document, original bytes, writable types |
| [0003](0003-zoom-and-fit.md) | Zoom limits, fit width, fit page |
| [0004](0004-search.md) | Streaming find and its PDFKit quirks |
| [0005](0005-reading-position.md) | Reading-position store |
| [0006](0006-menus-and-views.md) | Menus, history, sidebar, invert colors |
| [0007](0007-build-and-release.md) | XcodeGen, schemes, signing, DMG, UI smoke test |

Older records: [document architecture](../features/document-architecture/DECISION.md),
[reading position notes](../features/remember/NOTES.md).
