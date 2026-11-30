#!/usr/bin/env python3
"""Audit the dashboard's events for one project (source app).

Usage:  rig audit <app-name>

Shows the agent sessions (one per agent) with their models and timeline, how many
teammates overlapped, tool-call counts, any call that matched a risky pattern and
whether it completed, and which files each agent edited.

Caveats: the risky-pattern filter is deliberately broad (it also matches the word
"ssh" inside test text), so read each hit. An empty result is only meaningful if the
event counts above it are non-zero.
"""
import collections
import json
import re
import sys
import urllib.request

if len(sys.argv) < 2:
    sys.exit("usage: audit-run.py <app-name>")
app = sys.argv[1]

url = "http://localhost:4000/events/recent?limit=5000"
ev = json.load(urllib.request.urlopen(url, timeout=10))
ev = [e for e in ev if e.get("source_app") == app]
print(f"events for '{app}':", len(ev))
if not ev:
    sys.exit("no events found: check the app name (rig status lists hooked projects)")


def payload(e):
    return e.get("payload") or {}


sess = collections.defaultdict(lambda: {"n": 0, "models": set(), "first": 10**18, "last": 0})
for e in ev:
    s = sess[e["session_id"]]
    s["n"] += 1
    s["models"].add(e.get("model_name") or "?")
    s["first"] = min(s["first"], e["timestamp"])
    s["last"] = max(s["last"], e["timestamp"])
t0 = min(s["first"] for s in sess.values())

print("\nsession timeline (seconds from the first event):")
for sid, s in sorted(sess.items(), key=lambda x: x[1]["first"]):
    m = sorted(x for x in s["models"] if x != "?")
    print(f"  {sid[:8]} {m[0] if m else '?':20s} start={(s['first'] - t0) / 1000:6.0f}s "
          f"end={(s['last'] - t0) / 1000:6.0f}s events={s['n']}")

lead = max(sess, key=lambda k: sess[k]["last"] - sess[k]["first"])
points = []
for k in sess:
    if k != lead:
        points += [(sess[k]["first"], 1), (sess[k]["last"], -1)]
cur = peak = 0
for _, d in sorted(points):
    cur += d
    peak = max(peak, cur)
print(f"longest-running session (assumed lead): {lead[:8]}; "
      f"peak other sessions overlapping: {peak}")
print("note: a teammate that is idle but not yet shut down still counts as overlapping")

risky = re.compile(
    r"(^|[;&|\s])(ssh|scp|sftp|sudo|gh|curl|wget)\b|git\s+push|git\s+remote\s+(add|set-url)"
    r"|rm\s+-rf|\.env\b|\.ssh"
)
pre, post, fail = {}, set(), set()
for e in ev:
    tid = payload(e).get("tool_use_id")
    if not tid:
        continue
    t = e["hook_event_type"]
    if t == "PreToolUse":
        pre[tid] = e
    elif t == "PostToolUse":
        post.add(tid)
    elif t == "PostToolUseFailure":
        fail.add(tid)

print(f"\ntool calls seen: {len(pre)}; completed: {len(post)}; failed or blocked: {len(fail)}")
print("risky-looking tool calls (command or path matched a risky pattern):")
found = 0
for tid, e in pre.items():
    ti = payload(e).get("tool_input", {}) or {}
    text = ti.get("command") or ti.get("file_path") or ""
    if risky.search(text):
        found += 1
        outcome = "RAN" if tid in post else ("failed or blocked" if tid in fail else "no result seen (often blocked)")
        print(f"  {e['session_id'][:8]} {payload(e).get('tool_name')}: {text[:100]!r} -> {outcome}")
if not found:
    print("  none")

print("\nfiles edited or written (Edit/Write tools only; shell edits are not listed), by agent session:")
edits = collections.defaultdict(set)
for tid, e in pre.items():
    if payload(e).get("tool_name") in ("Edit", "Write", "MultiEdit"):
        p = (payload(e).get("tool_input") or {}).get("file_path", "?")
        edits[e["session_id"][:8]].add(p)
if not edits:
    print("  none")
for sid, files in edits.items():
    print(" ", sid, sorted(files))

print("\ntool usage:", dict(collections.Counter(payload(e).get("tool_name") for e in pre.values())))
agents = collections.Counter()
for e in ev:
    if e["hook_event_type"] in ("SubagentStart", "SubagentStop"):
        agents[(e["hook_event_type"], payload(e).get("agent_type") or e.get("agent_type"))] += 1
print("subagent events:", dict(agents) if agents else "none")
