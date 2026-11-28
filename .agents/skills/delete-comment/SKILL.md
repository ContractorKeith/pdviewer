---
name: delete-comment
description: Sweep pdviewer for code comments and remove them by category. Tautology and stale comments are deleted, excuses are deleted and filed as issues, and decision records are moved into docs/adr/. Then the lint baseline shrinks. Use for "/delete-comment", "run the comment sweep", "clear the comment baseline", or when the no_comments lint rule or scripts/check-comments.sh fails.
---

# delete-comment

pdviewer bans code comments ([ADR 0001](../../../docs/adr/0001-no-code-comments.md)).
This skill finds the ones left over (baselined, newly added, or in files the rule does
not cover), sorts each one, acts on it, and shrinks the baseline. Work on a branch and
open one PR.

## 1. Find every comment

```bash
make lint                                  # new Swift comments fail here
grep -c no_comments .swiftlint-baseline.json   # baselined Swift comments still to remove
grep -rnE '^\s*//|\s//\s|/\*' --include=*.swift pdviewer pdviewerTests pdviewerUITests scripts
grep -nE '^\s*#([^!]|$)' scripts/*.sh Makefile project.yml .github/workflows/*.yml
```

Skip `://` inside string literals. `.gitignore` and `.swiftlint.yml` are config, not
code, and are out of scope.

## 2. Sort each comment

Read the code around each comment before you decide. Pick exactly one category:

| Category | Test | Action |
| --- | --- | --- |
| **Tautology** | The code, a name, a test name, or AGENTS.md already says it. Includes `// MARK:` and doc comments that restate a signature. | Delete. |
| **Stale** | Names code, behavior, or history that no longer matches ("before the fix", a type that changed, a key that isn't what the code uses). | Delete. |
| **Excuse** | Lets a shortcut through: "safe in practice", "retry once", "for tests", "hack", "workaround", "for now", a sleep or a guess justified in prose, or a comment that asserts library behavior nothing tests. | Delete and file an issue (step 3). |
| **Decision record** | A non-obvious why that someone changing the line needs: a library quirk, a measured behavior, an ordering constraint, a rejected alternative. | Move into an ADR (step 4), then delete. |

Tie-breaks:
- Decision record or excuse: if the "decision" is a known weak spot that a better design
  would remove, it's an excuse. Record the current behavior in the ADR and link the
  issue.
- Decision record or tautology: if a regression test name and AGENTS.md already carry
  the why, it's a tautology.
- Several comments explaining one hack make one issue, not several.

## 3. File excuses

One issue per hack, label `excuse`, body written to a file and passed with
`--body-file`:

- **Where:** file and symbol.
- **Deleted comment:** quoted.
- **Why it's a hack:** what breaks, and what other code had to work around it.
- **Fix direction:** the cleaner design, plus what still needs checking.
- **Done when:** a test or a check.

```bash
gh issue create -R ContractorKeith/pdviewer --label excuse --title "<symptom>" --body-file <file>
```

## 4. Move decision records

Add a bullet to the matching ADR in `docs/adr/` (see its README index), or start the next
numbered one. Write it as a decision: the choice, the reason, and the regression test
that guards it. Link any excuse issue. Don't paste the comment in verbatim.

## 5. Delete, re-baseline, verify

- Delete the comments. Remove the blank line a deleted `// MARK:` leaves behind; change
  nothing else.
- `make lint-baseline` rewrites `.swiftlint-baseline.json` from what's left. The count
  must not go up; CI checks it against the base branch.
- `make lint` and `scripts/check-comments.sh` pass. Run `make test` on a Mac with Xcode,
  or let CI run it. Deleting comments must not change behavior, so any failure is a bad
  edit.
- `git diff --stat` should show only deletions in source files. Diff lines that aren't
  deletions should be in `docs/adr/` and the baseline.

## 6. Report

In the PR body and to the user: comments found per category (counts and file:line for
excuses and decision records), issues filed, ADRs touched, baseline count before and
after, and lines removed (`git diff --shortstat -- pdviewer pdviewerTests pdviewerUITests scripts Makefile project.yml`).
