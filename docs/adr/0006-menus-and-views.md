# 0006: Menus, navigation history, and views

Date: 2026-10-31 (recorded 2026-11-28 from code comments). Status: accepted.

## Decisions

- **History records explicit jumps only** (`NavigationHistory`): go to page, outline
  clicks, First/Last Page. Ordinary scrolling and Next/Previous Page are not recorded.
  First and Last are big jumps, so the Go menu sends them through `history.jump`.
- **⌘= is a second, hidden Zoom In item.** US keyboards type "+" as ⇧=, so ⌘+ alone
  misses the unshifted key.
- **The system sidebar menu item is replaced** (`CommandGroup(replacing: .sidebar)`) so
  the View menu has one sidebar toggle, not two.
- **`OutlineItem.children` is nil when empty**, so `List(children:)` shows no disclosure
  triangle on leaves. The outline is rebuilt when the PDFView changes, not on each page
  change.
- **`ThumbnailsView` re-sets `pdfView` in `updateNSView`.** Setting it syncs selection
  and scrolling, and the PDFView may not exist yet at make time.
- **Invert colors is `CIColorInvert` plus a 180° `CIHueAdjust`**, which makes white
  pages dark while keeping colors recognizable.
