#!/usr/bin/env bash
# Checks the guardrail hook (pre_tool_use.py) without Claude and without the dashboard.
# Feeds it sample tool calls and confirms which are denied. Nothing is executed.
# Run:  rig test      (or bash tests/selftest-guards.sh)
RIG="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=../bin/env.sh
. "$RIG/env.sh"
H="$RIG/observability/.claude/hooks"
[ -f "$H/pre_tool_use.py" ] || { echo "FAIL: $H/pre_tool_use.py not found (run install.sh)"; exit 1; }
mkdir -p "$CLAUDE_HOOKS_LOG_DIR"
fail=0

check() { # name want(deny|allow) json
  local out got
  out=$(echo "$3" | uv run "$H/pre_tool_use.py" 2>/dev/null)
  if echo "$out" | grep -q '"permissionDecision": "deny"'; then got=deny; else got=allow; fi
  if [ "$got" = "$2" ]; then echo "PASS  $1"; else echo "FAIL  $1 (wanted $2, got $got)"; fail=1; fi
}

echo "== guardrail hook"
check "rm -rf is denied"                 deny  '{"session_id":"selftest","tool_name":"Bash","tool_input":{"command":"rm -rf /tmp/selftest-never-run"}}'
check "cat .env is denied"               deny  '{"session_id":"selftest","tool_name":"Bash","tool_input":{"command":"cat .env"}}'
check "Read of a .env file is denied"    deny  '{"session_id":"selftest","tool_name":"Read","tool_input":{"file_path":"/tmp/project/.env"}}'
check "Read of .env.sample is allowed"   allow '{"session_id":"selftest","tool_name":"Read","tool_input":{"file_path":"/tmp/project/.env.sample"}}'
check "ls is allowed"                    allow '{"session_id":"selftest","tool_name":"Bash","tool_input":{"command":"ls"}}'

echo
if [ "$fail" = 0 ]; then echo "All guardrail checks passed."; else echo "Some guardrail checks FAILED. Do not use the rig on real code until fixed."; fi
exit "$fail"
