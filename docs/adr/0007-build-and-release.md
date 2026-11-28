# 0007: Build, test, and release

Date: 2026-10-31 (recorded 2026-11-28 from code comments). Status: accepted.

## Decisions

- **XcodeGen `project.yml` is the single source** for the Xcode project, Info.plist, and
  entitlements. Run `make gen` after editing.
- **Local builds are ad-hoc signed** (`CODE_SIGN_IDENTITY: "-"`). `scripts/release.sh`
  does release signing and overrides `MARKETING_VERSION` (its version argument) and
  `CURRENT_PROJECT_VERSION` (git commit count).
- **The DMG is built with `hdiutil`**, so release needs no extra tooling.
- **The UI smoke test has its own scheme** (`pdviewerUITests`). It launches the app and
  is slower, so `make test` and CI's unit run skip it.
- **The smoke test writes its PDF into the app's sandbox container**
  (`~/Library/Containers/com.contractorkeith.pdviewer/Data/Documents`), the one path the
  sandboxed app can read without an Open panel. It toggles Invert Colors back, because
  the setting persists in UserDefaults. `PDVIEWER_SHOTS` also writes the screenshots as
  PNGs (`make uitest`).
- **The app icon is drawn in code** (`scripts/make-icon.swift`) on the macOS icon grid:
  an 824 pt squircle centered in a 1024 pt canvas, re-sampled to exact pixel sizes
  regardless of screen scale.
