# Brief: <one-line goal>   (copy this file and fill it in; pass it to `rig work <repo> <brief.md>`)

Repo: `<repo name>`. You work in a worktree on branch `build/NNN`. No SSH, no network, no installs.

## Why this matters
<Two or three sentences: what the code does, who depends on it, and what must never break.
If the code is a security boundary (an allowlist, a permission check, a parser of untrusted
input), say so: a human will read the final diff line by line.>

## Goal
<What should be better afterwards, in plain words. Say what must NOT change (public behavior,
exit codes, file formats).>

## Allowed files (the only files that may be edited)
- `<path/to/file>`
- `tests/<name>` and new files under `tests/`

## Forbidden files (report on them if asked, never edit)
`<workflow files, README, config examples, anything with uncommitted work in the original repo>`

## Acceptance checks (observable and testable)
1. All existing tests still pass: `<exact test command>` currently reports `<result>`.
2. New tests for: <list the edge cases you care about: empty input, wrong types, injection
   characters, boundary lengths, missing config, ...>. Each written first.
3. <Static check, for example `shellcheck <files>` clean, or each suppression justified.>
4. The diff changes only the allowed files and does not change existing behavior except: <list>.
5. Mutation check by the tester, in a scratch copy only: weaken one rule, confirm a new test fails.

## Also report (do not edit)
<Optional: things the reviewer should read and report on without changing them.>

## Not doing
<Scope you are deliberately leaving out. This stops the team from drifting.>

## Test command
`<exact command>`

## Rules of thumb for good briefs
- One goal per brief. If you wrote "and also", split it.
- Name the allowed files. Teams are not isolated from each other; disjoint files avoid conflicts.
- Tests must never reach the real network, real hardware or real credentials. Say so, and say
  what to use instead (a temporary HOME, stub programs first on PATH, loopback addresses).
- State the test command exactly; the tester runs it and quotes the result.
