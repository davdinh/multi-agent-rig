# multi-agent-rig

A small, supervised setup for running **several Claude Code agents as a team**, watching every
action they take on a live dashboard, and keeping their work on a separate git branch that you
review and merge yourself.

It is a learning and working rig, not a CI system and not a product. It is built from a public
video, an open-source dashboard and Claude Code's experimental "agent teams" feature, plus a set of
guardrails we added after trying it on real work.

## What you get

| Piece | What it does |
| --- | --- |
| `rig` command | One word per job: `rig start`, `rig stop`, `rig work`, `rig add`, `rig audit`, ... |
| Live dashboard | Every tool call and message from every agent, one lane per agent, at http://localhost:5173 |
| tmux panes | Each teammate opens in its own pane so you can watch them work |
| A fixed team of agents | One **lead** (orchestrator), a **planner**, an **implementer**, a **tester**, a **reviewer** and a **verifier** |
| A safe sandbox for real code | `rig work` makes a private clone with **no git remote**, a separate branch and strict deny rules (no ssh, sudo, curl, push, ...) |
| Guardrail hooks | Block `rm -rf` and `.env` access; checked by `rig test` |
| Independent checks | `rig audit` (what did the agents do?), `rig reauthor` (put your name on the commits, prove contents are identical) |

## Why it exists (the full purpose)

Agent teams can do a lot of work in parallel, but three things go wrong quickly if you just turn
them loose: you cannot see what is happening, they edit things you did not intend, and the cost and
risk grow with every extra agent. This rig answers those problems:

1. **See everything.** Hooks send each agent event to a local dashboard, so "what did it just do?"
   always has an answer.
2. **Keep it small and supervised.** One orchestrator, a fixed small roster (at most 3 teammates plus
   a verifier), and one human gate: the lead shows a plan and waits for your "approved" before any
   file is edited.
3. **Keep your real repository out of reach.** Agents work in a private clone and worktree with no
   remote. Nothing can be pushed from there. You fetch the branch, read the diff and merge yourself.
4. **Check the result yourself.** The team's report is a claim, not evidence. The docs list the
   independent checks to run (re-run tests, check which files changed, try a mutation, audit events).
5. **Make it repeatable.** One installer, one command, written down, so a coworker can have the same
   setup without redoing our trial and error. (The installer itself takes a few minutes; installing WSL
   and logging in to Claude Code come first and depend on your machine.)

## How it fits together

```
you ──► rig ──► tmux session "obs"  ──► dashboard (Bun server + Vue client, SQLite)  ◄── hook events
         │                                  http://localhost:5173                            ▲
         └────► tmux session "rig" ──► claude --agent rig-lead  (orchestrator)              │
                                          ├─ rig-planner     read-only plan                 │
                                          ├─ rig-implementer edits allowed files, commits   │
                                          ├─ rig-tester      runs tests, edits nothing      │
                                          ├─ rig-reviewer    read-only review               │
                                          └─ rig-verifier    tries to disprove findings ────┘
                                     working in:  ~/rig/work/<repo>-build-NNN  (branch build/NNN, no remote)
```

## Requirements

- Windows 11 with **WSL2 + Ubuntu 24.04** (or any Linux). tmux does not exist on native Windows.
- **Claude Code** installed in that Ubuntu and logged in, via a route your team approves.
- Network access to github.com, astral.sh, bun.sh and just.systems (the installer downloads from them).
- About 1 GB of disk. Nothing needs admin rights except `sudo apt install` for a few packages.

## Quick start

```bash
# inside Ubuntu (WSL)
git clone <this repo> ~/multi-agent-rig
cd ~/multi-agent-rig
./install.sh            # asks before running each download; add --yes to skip the questions
```

Then:

```bash
rig help                # open a new terminal first so ~/.bashrc is reloaded
rig test                # guardrail self-test
rig start               # dashboard + Claude in tmux on the throwaway practice repo
```

Open http://localhost:5173 and ask Claude, inside the tmux session:

> Build a new agent team of 2 Haiku teammates. One adds an `average_word_length` function to
> `src/wordstats.py`. The other writes tests for it in `tests/test_wordstats.py`. Do not touch any
> other files.

You should see two extra panes appear and two extra lanes in the dashboard. When you are done: `rig stop`.

If something fails, read [docs/troubleshooting.md](docs/troubleshooting.md). The most common problem
on a company network is a TLS certificate error; the fix is documented there.

Optional Windows shortcuts (a `rig` command for PowerShell, and Start Menu entries "Start Rig",
"Stop Rig", "Rig Dashboard"): run `windows/install-windows.ps1` in PowerShell.

## Documentation

| Read | When |
| --- | --- |
| [docs/usage.md](docs/usage.md) | Every command, the two workflows, writing a brief, reviewing and merging results, tmux tips |
| [docs/safety.md](docs/safety.md) | **Before using it on company code**: what is enforced, what is only asked of the agents, known gaps |
| [docs/troubleshooting.md](docs/troubleshooting.md) | Something does not work |
| [docs/design.md](docs/design.md) | Why it is built this way, and what we learned on the first real run |

## What it is not

- Not a CI system, and not a replacement for code review. A human reads the diff.
- Not cloud sandboxes. The video also uses E2B cloud sandboxes; this kit does not include them
  (they send code to a third-party service, so check policy first).
- Not an approval. It does not change your company's rules about AI tools or which code they may touch.
  Check your team's policy first.
- Not finished. Agent teams are an experimental Claude Code feature, and the dashboard is an upstream
  open-source project pinned to one tested commit.

## Status

Tested on WSL2 Ubuntu 24.04 with Claude Code 2.1.332 and the dashboard at upstream commit `8a6e5cf`.
One real task was run end to end (see [docs/design.md](docs/design.md)). Open items are listed in
[docs/safety.md](docs/safety.md), notably that the network-blocking deny rules were verified for the main
session but not yet for real teammates.

## Repository map

```
install.sh              one-shot installer (safe to re-run)
bin/                    rig, start-rig.sh, stop-rig.sh, env.sh, fix-launchers.sh
agents/                 the six agent definitions (copied to ~/.claude/agents)
tests/                  selftest-guards.sh, selftest-hooks.sh, selftest-deny.sh (optional, uses tokens)
tools/                  audit-run.py (rig audit), reauthor.sh (rig reauthor)
templates/practice/     the throwaway practice repo
briefs/example-brief.md template for task briefs
windows/                optional Windows shortcuts
docs/                   usage, safety, troubleshooting, design
```

## Credits

- The idea and workflow come from the video "Claude Code Multi-Agent Orchestration with Opus 4.6,
  Tmux and Agent Sandboxes" (IndyDevDan, 2026).
- The dashboard is [disler/claude-code-hooks-multi-agent-observability](https://github.com/disler/claude-code-hooks-multi-agent-observability),
  cloned at install time (not copied into this repo). Check its license before redistributing it.
- Agent roles are adapted from our own internal review and build agents.
