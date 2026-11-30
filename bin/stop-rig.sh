#!/usr/bin/env bash
# Stop the rig: the Claude tmux session, then the dashboard, keeping the event history.
# We do NOT call the dashboard's own `just stop`: its reset script deletes the SQLite
# write-ahead log and with it the most recent events. Ctrl+C lets the server close
# its database cleanly.
RIG="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=env.sh
. "$RIG/env.sh"

tmux kill-session -t rig 2>/dev/null && echo "stopped session rig" || echo "no session rig"

if tmux has-session -t obs 2>/dev/null; then
  tmux send-keys -t obs C-c
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    curl -s -o /dev/null --max-time 1 http://localhost:4000/health || break
    sleep 1
  done
  tmux kill-session -t obs 2>/dev/null && echo "stopped session obs"
else
  echo "no session obs"
fi

# Last resort: anything still listening on the dashboard ports
for port in 4000 5173; do
  pid=$(ss -ltnp 2>/dev/null | awk -v p=":$port" '$4 ~ p"$" {print $NF}' | grep -oE 'pid=[0-9]+' | head -1 | cut -d= -f2)
  [ -n "$pid" ] && { echo "force-stopping leftover pid $pid on port $port"; kill "$pid"; }
done

echo "--- leftovers (should be empty):"
tmux ls 2>&1 | grep -v "no server running" || true
pgrep -af "bun|vite" | grep -v pgrep || true
