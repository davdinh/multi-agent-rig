#!/usr/bin/env bash
# Checks that a hook event really reaches the dashboard. Needs the dashboard running.
# Run:  rig start dashboard && rig test
RIG="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=../bin/env.sh
. "$RIG/env.sh"
H="$RIG/observability/.claude/hooks"
id="selftest-$$-$(date +%s)"

echo "== event delivery"
curl -s -o /dev/null --max-time 3 http://localhost:4000/health || { echo "FAIL  dashboard server is not running"; exit 1; }
echo "{\"session_id\":\"$id\",\"tool_name\":\"Bash\",\"tool_input\":{\"command\":\"ls\"}}" \
  | uv run "$H/send_event.py" --source-app rig-selftest --event-type PreToolUse
sleep 1
if curl -s --max-time 5 "http://localhost:4000/events/recent?limit=50" | grep -q "$id"; then
  echo "PASS  the hook event arrived in the dashboard (app: rig-selftest)"
else
  echo "FAIL  the event did not arrive; see docs/troubleshooting.md"; exit 1
fi
