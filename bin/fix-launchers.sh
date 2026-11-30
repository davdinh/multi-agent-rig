#!/usr/bin/env bash
# Repair the rig launchers: executable bits and the "rig" command on your PATH.
# Run this if "rig" stops working (editing files through the Windows view of WSL can
# remove the executable bit).
RIG="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
chmod +x "$RIG"/*.sh "$RIG/rig" "$RIG"/tests/*.sh "$RIG"/tools/*.sh 2>/dev/null
mkdir -p "$HOME/.local/bin"
rm -f "$HOME/.local/bin/rig"
printf '#!/usr/bin/env bash\nexec bash "%s/rig" "$@"\n' "$RIG" > "$HOME/.local/bin/rig"
chmod +x "$HOME/.local/bin/rig"
ls -la "$HOME/.local/bin/rig"
