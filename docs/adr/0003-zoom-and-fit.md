# 0003: Zoom limits and fitting

Date: 2026-11-01 (recorded 2026-11-28 from code comments). Status: accepted.

## Decisions

- **Minimum scale 0.1, maximum 8** (`ReaderController.minScaleFactor`/`maxScaleFactor`).
  0.1 is PDFView's own hard floor: lower values are silently raised. PDFView's default
  floor is 0.25, which is too high for fit width on 48-inch plan sheets (issue #6).
  Regression test: `ReaderControllerTests`, the 48x36 in sheet (3456x2592 pt) must fit a
  650 pt wide view.
- **Set scale limits before `autoScales`** (`PDFKitView.makeNSView`). In the other order
  a zero-sized view clamps the scale to the floor and silently turns auto-fit off. The
  same test builds the view zero-sized and then lays it out, which is when the floor
  applies. Unit tests set the same limits on their window-less PDFView.
- **Fit width is `autoScales = true`.** Whether that fits width in every display mode is
  unverified; see [#13](https://github.com/ContractorKeith/pdviewer/issues/13).
- **Fit page computes the scale** from the current page's display-box size (swapped for
  90/270 degree rotation) against the view bounds minus page-break margins. It falls
  back to `scaleFactorForSizeToFit` when either size is zero.
- **Print** uses `PDFView.print(with:autoRotate: true)`, so pages rotate to fit the paper.
