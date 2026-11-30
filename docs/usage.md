# Using the rig

Everything is one command, `rig`. Run `rig help` any time.

## 1. The commands

| Word | What it does |
| --- | --- |
| `rig start` | Start the dashboard, then Claude in a tmux session on the practice repo |
| `rig start dashboard` | Dashboard only |
| `rig stop` | Stop everything but keep the event history. Run it from a normal terminal, not inside the Claude session you are stopping |
| `rig restart` | Stop, then start |
| `rig status` | What is running, how many events, which projects are hooked |
| `rig open` | Open the dashboard in your browser |
| `rig attach` | Re-attach to a running Claude tmux session |
| `rig team "<task>"` | Print a ready-to-paste agent-team prompt |
| `rig add [--strict] <folder> [name]` | Hook a project into the dashboard. Merges into an existing `.claude/settings.json` (keeps a `.bak-` copy), safe to repeat. `--strict` also adds the deny rules |
| `rig work <repo> "<task or brief.md>"` | Private clone + worktree + strict settings, then start the orchestrator |
| `rig audit <app-name>` | Summarize what the agents did for one project |
| `rig reauthor <clone> <branch> "<Name>" "<email>"` | Copy a branch with the commits re-authored to you |
| `rig test` | Check the guardrail hooks, and event delivery if the dashboard is up |
| `rig logs` / `rig clear` | Follow dashboard output / erase history (asks first) |

Windows: if you ran `windows/install-windows.ps1`, `rig ...` also works in PowerShell, and the Start Menu
has **Start Rig**, **Stop Rig** and **Rig Dashboard**.

## 2. Workflow A: watch agents on your own project

Use this when you just want to see what Claude and its teammates do.

```bash
rig add ~/code/myproject          # hooks the project in; events show up under "myproject"
rig start dashboard
cd ~/code/myproject
tmux new -s work                  # teams show split panes only inside tmux
claude
```

In Claude, ask for a team ("Build a new agent team of 2 Haiku teammates. ..."). Give every teammate its
own files, because teammates share your working folder and can overwrite each other.

## 3. Workflow B: a supervised task on real code (`rig work`)

Use this when the agents will change code you care about.

1. **Write a brief.** Copy `briefs/example-brief.md`, fill it in (see section 4).
2. **Commit what you want the team to see** in the source repo. The private clone contains committed
   history only; `rig work` prints a note if your original has uncommitted changes.
3. **Start it:** `rig work ~/code/myrepo ~/rig/briefs/my-brief.md`. In your Linux terminal the path may
   also be under `/mnt/c/...` for repos on Windows.
4. **Accept the trust prompts** Claude shows (once per folder). They name folders under `~/rig/`; if a
   prompt names anything else, choose "No" and investigate.
5. **Read the plan** the lead shows. Approve only if all of this is true:
   - the allowed files are exactly the ones you meant,
   - the forbidden files are listed,
   - tests come first,
   - nothing needs ssh, hardware or the network.
   Reply with answers to any questions the lead asks, then say "approved".
6. **Watch.** Open the dashboard. You should see a lane per agent and at most 3 teammates plus the
   verifier. Do not type into teammate panes; talk to the lead only. Move between panes with
   `Ctrl+B` and an arrow key.
7. **Permission prompts:** allow test commands and read-only git; deny and report anything with `ssh`,
   `scp`, `sudo`, `gh`, `curl`, `wget` or `git push`. Those are already blocked, so seeing one is worth
   mentioning to whoever maintains the rig.
8. When the lead finishes it names the branch (for example `build/001`) and a report at
   `~/rig/reports/build-001.md`.

## 4. Writing a good brief

- One goal. If you wrote "and also", split it.
- Name the **allowed files** and the **forbidden files**.
- Give testable **acceptance checks** and the **exact test command**.
- Say what the tests must never touch (real network, real hardware, real credentials) and what to use
  instead (a temporary HOME, stub programs first on PATH, loopback addresses).
- List "Not doing" so the team does not wander.
- If the code is a security boundary, say so. A human will read the final diff line by line.

## 5. Check the result yourself

The team's report is a claim, not evidence. Before trusting it, in the worktree
(`~/rig/work/<repo>-build-NNN`):

```bash
git log --oneline <base>..HEAD            # base is "rig-src": the source commit
git diff --stat rig-src..HEAD             # only the allowed files?
git remote -v                             # must print nothing
git status --short                        # must print nothing
bash tests/...                            # re-run the tests yourself
```

Then:

- Read the whole diff. For a small change this takes five minutes and is the real review.
- Try one **mutation**: in a scratch copy only, weaken one rule and confirm a test fails.
- Run `rig audit <app-name>` to see sessions, models, risky-looking calls and which files each agent
  edited. The risky filter is broad on purpose; read each hit. An empty list is only meaningful if the
  event counts above it are non-zero.
- Confirm your original repository did not change: same HEAD, same status.

## 6. Bring the work back, and publish it yourself

The team never pushes. You do, once you have read the diff.

```bash
# 1. optionally put your name on the commits (Co-Authored-By lines are kept; contents are proven identical)
rig reauthor ~/rig/work/myrepo build/001 "Your Name" "you@example.com" rig-src

# 2. copy the branch into your real repo (local only), then fast-forward your branch
git -C ~/rig/work/myrepo push /path/to/your/repo build/001-authored:refs/heads/build/001-authored
git -C /path/to/your/repo merge --ff-only build/001-authored

# 3. push with your own credentials
git -C /path/to/your/repo push origin main
```

If your repo lives on Windows, run steps 2 and 3 from Git Bash there; use a plain `git push` and sign in
when asked. A merge that is not a fast-forward means your branch moved: stop and look.

## 7. tmux in 60 seconds

| Keys | Does |
| --- | --- |
| `Ctrl+B`, then `D` | Detach (Claude keeps running); `rig attach` to come back |
| `Ctrl+B`, then arrow key | Move between panes |
| `Ctrl+B`, then `[` | Scroll mode (arrows or PageUp); `Escape` leaves it |
| `Ctrl+B`, then `z` | Zoom a pane to full screen and back |
| `tmux ls` | List sessions: `obs` is the dashboard, `rig` is Claude |

## 8. Keeping the cost down

- Use Haiku teammates for tests and mechanical work; the agent files already set the tester to Haiku.
- Keep teams small. The lead is limited to 3 teammates plus a verifier.
- Check which billing route Claude is using. If the banner says "API Usage Billing", you are on an API
  key, which is metered per token.
- Stop the rig when you are done (`rig stop`); idle sessions still hold open connections.

## 9. Uninstall

```bash
rig stop
rm -rf ~/rig ~/.local/bin/rig
rm ~/.claude/agents/rig-*.md            # only if you did not edit them
# delete the "RIG-KIT" block from ~/.bashrc
```

On Windows, delete `%USERPROFILE%\.local\bin\rig.cmd` and the three Start Menu entries.
