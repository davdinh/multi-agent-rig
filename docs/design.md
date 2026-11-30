# Design: why it is built this way, and what we learned

## The starting point
A video on Claude Code agent teams, an open-source hook dashboard, and the question "can one
orchestrator spawn as many agents as it wants and one-shot everything?" We tried the dashboard and agent
teams on a throwaway repo first, then a real task. The answer to the question was "yes to the
orchestrator, no to unlimited and unsupervised". These are the decisions that followed.

## Decisions

### One orchestrator, a small fixed roster
The lead plans and coordinates; five specialists do the work: planner, implementer, tester, reviewer,
verifier. The cap is **3 teammates alive at once plus 1 verifier**. Reasons:

- More agents cost more and collide on files. Teammates share a working folder; there is no isolation.
- Most of the hard problems on real projects are people and permission blockers (waiting for an answer,
  a password, an owner's approval). Agents cannot clear those. Agents are good at well-specified code
  tasks with tests.
- In the video the author ran out of his plan's usage during the multi-team demo and switched to metered
  API billing, and only 6 of 8 sandbox rebuilds worked even after a follow-up team.

### One human gate, at the plan
The lead shows a plan with allowed and forbidden files and waits for an explicit "approved". After that
the work runs unattended inside a sandbox. This is the cheapest place for a human to catch a wrong
direction, and it matches how we already reviewed code manually.

### Sandbox by git, not by promises
`rig work` makes a private clone, **removes its remote**, and works on a new branch in a worktree. The
team cannot push because there is nowhere to push to, and cannot touch your real branch. Deny rules add
a second layer. Both are enforced mechanisms; prompts are only a third, soft layer.

### Different models for different jobs
Planner, implementer, reviewer and verifier run on Sonnet; the tester runs on Haiku (it mostly runs
commands and reports). The verifier is a skeptic: it tries to **disprove** each reviewer finding with a
quoted line of code, which filters out confident but wrong findings.

### Do not trust the report: verify it
Every claim in a team report should be re-checked cheaply: re-run the tests, check the diff scope, try a
mutation, audit the event log. The docs list these steps because they found things the report glossed
over.

### Keep the dashboard upstream, pinned, and local
We clone the open-source dashboard at install time and pin a tested commit rather than copying it. The
installer enables the `.env` guard (disabled upstream) and leaves out every option that would send event
text to an external API.

## The first real run (summary)
Task: harden a small security-sensitive shell script (an SSH allowlist) and its tests, with no hardware
and no network. Result, re-verified independently by the person running it:

- Tests went from 14 to 48, all passing; static analysis (`shellcheck`) clean.
- A real missing validation was found and fixed (a configuration value that reached `ssh` unchecked and
  could have been read as an option).
- Only the two allowed files changed; the original repository was untouched; nothing was pushed by the
  team.
- Four mutation checks (deliberately weakening a rule) were each caught by a named test.
- The reviewer's medium findings were not auto-fixed; they were listed for the human to decide.
- It took about 14 minutes and one plan approval.

## Things that went wrong on the way (and are now fixed or documented)

| Problem | Fix |
| --- | --- |
| HTTPS failed inside WSL behind a company proxy | Install the company root certificate in Ubuntu; never `curl -k` |
| The dashboard's `just stop` deleted recent events | `rig stop` stops it gently (Ctrl+C) instead |
| The `.env` guard was off upstream | The installer enables it; note it also blocks `*.env.example` |
| The starting prompt was swallowed by `--add-dir` | `rig work` puts the prompt after `--` |
| A background `git push` hung on a hidden sign-in window | Documented; check for `git-credential-manager` |
| Running a hardware-check script on Windows raised repeated admin prompts | Run such tests in WSL |
| Agent commits were authored as "Claude" | `rig reauthor` copies a branch with your identity and proves the contents are identical |
| My own audit script found nothing because it read the wrong JSON level | `audit-run.py` reads the nested payload and prints event counts so an empty result is not mistaken for success |

## Ideas not built (yet)
- A drill that proves the ssh/network deny rules hold for real **teammates**, not just the main session.
- Exempting `.env.example` from the `.env` guard deliberately.
- E2B (or another) cloud sandbox from the video, after checking company policy.
- Wiring other review workflows into the same dashboard.
