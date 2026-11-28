# 0001: No code comments

Date: 2026-11-28. Status: accepted.

## Decision

Source files carry no comments: Swift (`//`, `///`, `/* */`, `// MARK:`), shell, Makefile,
and YAML build config (`#`). Shebang lines are not comments.

- The "what" goes in names: types, functions, and test names.
- The "why" goes in an ADR in this folder.
- A shortcut that needs a comment to excuse it gets a GitHub issue instead.

## Why

An audit on 2026-11-28 sorted every comment in the repo. Most repeated the code
(tautologies) or AGENTS.md. A handful were excuses: a "safe in practice" or a "retry
once" that let a shortcut through review, which later code copied. One was stale. The
real decisions, about a dozen, were spread across files where nobody looking at the
design would find them. They are now in ADRs 0002 to 0007.

## Enforcement (ratchet)

- SwiftLint custom rule `no_comments` in `.swiftlint.yml` flags every comment and doc
  comment in `pdviewer/`, `pdviewerTests/`, and `pdviewerUITests/` as an error.
- Comments that exist when the rule lands, or that a later sweep has not removed yet, are
  listed in `.swiftlint-baseline.json`. `swiftlint lint --baseline` ignores them and fails
  on any new one. The baseline was empty when this ADR landed.
- `scripts/check-comments.sh` (run by `make lint` and CI):
  - fails if a PR's baseline has more `no_comments` entries than its base branch's, so
    the baseline can only shrink;
  - fails on `swiftlint:disable ... no_comments`;
  - fails on comments in `scripts/*.swift`, `scripts/*.sh`, `Makefile`, `project.yml`,
    and the CI workflow, which SwiftLint does not cover.
- `make lint-baseline` rewrites the baseline. Run it only after deleting comments.
- The `delete-comment` skill (`.agents/skills/delete-comment/`) repeats the sweep.

## Costs accepted

- No doc comments, so Xcode Quick Help shows nothing for our own types. The app has no
  external API consumers.
- Some whys now sit one click away from the code. The regression tests named in each ADR
  are what actually protect the behavior.
