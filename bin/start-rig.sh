#!/usr/bin/env bash
# Start the rig: dashboard (detached tmux session "obs"), then Claude in tmux session "rig".
#   start-rig.sh              dashboard, then Claude on the practice repo
#   start-rig.sh dashboard    dashboard only
set -euo pipefail
RIG="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=env.sh
. "$RIG/env.sh"

for t in tmux uv bun just claude; do
  command -v "$t" >/dev/null || { echo "Missing tool: $t (run the kit's install.sh, or see docs/troubleshooting.md)"; exit 1; }
done

# 1. Dashboard
if ! tmux has-session -t obs 2>/dev/null; then
  tmux new-session -d -s obs -c "$RIG/observability" just start
fi
for i in $(seq 1 30); do
  if curl -s -o /dev/null --max-time 2 http://localhost:4000/health \
     && curl -s -o /dev/null --max-time 2 http://localhost:5173/; then
    echo "Dashboard up: http://localhost:5173"; break
  fi
  [ "$i" = 30 ] && { echo "Dashboard did not come up in 30s. Check: tmux attach -t obs"; exit 1; }
  sleep 1
done

[ "${1:-}" = "dashboard" ] && exit 0

# 2. Claude in tmux (attach if the session already exists)
echo "Starting Claude in tmux session 'rig' (detach: Ctrl+B then D; scroll: Ctrl+B then [)"
exec tmux new-session -A -s rig -c "$RIG/practice" claude
