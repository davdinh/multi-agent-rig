#!/usr/bin/env bash
# Installer for the multi-agent rig. Run it inside Ubuntu (WSL) or another Linux.
#
#   ./install.sh                 interactive (asks before running any download)
#   ./install.sh --yes           do not ask
#   ./install.sh --no-tools      do not install uv, bun or just (only report them)
#   ./install.sh --sandbox       install ONLY into $RIG_HOME: no ~/.bashrc edit, no ~/.local/bin
#                                link, no ~/.claude/agents copy (for trying the installer)
#
# RIG_HOME (default ~/rig) is where everything goes. Safe to run again: it never
# overwrites your files, your settings, or an existing dashboard clone.
set -euo pipefail
# shellcheck source-path=SCRIPTDIR

KIT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RIG="${RIG_HOME:-$HOME/rig}"
DASH_REPO="https://github.com/disler/claude-code-hooks-multi-agent-observability.git"
DASH_PIN="8a6e5cf"      # the upstream commit this kit was tested with
YES=0; NO_TOOLS=0; SANDBOX=0

for a in "$@"; do
  case "$a" in
    --yes|-y) YES=1 ;;
    --no-tools) NO_TOOLS=1 ;;
    --sandbox) SANDBOX=1 ;;
    -h|--help) sed -n '2,13p' "$0"; exit 0 ;;
    *) echo "Unknown option: $a"; exit 1 ;;
  esac
done

say() { printf '\n== %s\n' "$*"; }
ask() { [ "$YES" = 1 ] && return 0; local r; read -r -p "$1 [y/N] " r; [[ "$r" =~ ^[Yy]$ ]]; }

# ---------------------------------------------------------------- 1. preflight
say "1. Checking the basics"
[ "$(uname -s)" = "Linux" ] || { echo "This installer is for Linux or WSL (Ubuntu). On Windows, install WSL first: see README.md"; exit 1; }
missing=()
for t in git curl unzip tmux python3; do command -v "$t" >/dev/null 2>&1 || missing+=("$t"); done
if [ "${#missing[@]}" -gt 0 ]; then
  echo "Missing: ${missing[*]}"
  echo "Install them, then run this again:  sudo apt update && sudo apt install -y ${missing[*]}"
  exit 1
fi
echo "git, curl, unzip, tmux, python3: ok"

set +e
tls_err="$(curl -sS -o /dev/null --max-time 20 https://github.com 2>&1)"; tls_rc=$?
set -e
if [ "$tls_rc" = 60 ]; then
  echo "TLS check FAILED (certificate problem). Your network probably re-signs HTTPS traffic."
  echo "Fix: trust your company root certificate in Ubuntu. See docs/troubleshooting.md, 'TLS / proxy errors'."
  exit 1
elif [ "$tls_rc" != 0 ]; then
  echo "Cannot reach github.com (curl exit $tls_rc): $tls_err"; exit 1
fi
echo "https://github.com reachable with a trusted certificate: ok"

# shellcheck source=bin/env.sh
RIG_HOME="$RIG" . "$KIT/bin/env.sh"

# ---------------------------------------------------------------- 2. tools
say "2. Tools: uv, bun, just"
install_tool() { # name url shell [args...]
  local name="$1" url="$2" sh="$3"; shift 3
  if command -v "$name" >/dev/null 2>&1; then echo "$name: already installed ($(command -v "$name"))"; return 0; fi
  if [ "$NO_TOOLS" = 1 ]; then echo "$name: MISSING (skipped because of --no-tools)"; return 0; fi
  mkdir -p "$RIG/installers"
  local f="$RIG/installers/$name-install.sh"
  curl -fsSL --max-time 60 -o "$f" "$url"
  echo "$name installer from $url ($(wc -c < "$f") bytes, sha256 $(sha256sum "$f" | cut -c1-16)...)"
  echo "  Review it first if you like:  less $f"
  if ask "  Run the $name installer?"; then "$sh" "$f" "$@"; else echo "  skipped $name"; fi
}
mkdir -p "$HOME/.local/bin"
install_tool uv   https://astral.sh/uv/install.sh sh
install_tool bun  https://bun.sh/install bash
install_tool just https://just.systems/install.sh bash --to "$HOME/.local/bin"
# shellcheck source=bin/env.sh
RIG_HOME="$RIG" . "$KIT/bin/env.sh"
for t in uv bun just; do command -v "$t" >/dev/null 2>&1 || echo "WARNING: $t is still missing; the rig will not work until it is installed"; done
if command -v claude >/dev/null 2>&1; then echo "claude: installed ($(claude --version 2>/dev/null | head -1))"
else
  echo "claude: NOT installed. Install Claude Code inside this Ubuntu and log in the way your team uses"
  echo "        (company-approved route), then run:  claude   (and /exit once you are logged in)."
fi

# ---------------------------------------------------------------- 3. kit files
say "3. Installing the rig files into $RIG"
mkdir -p "$RIG"/{tests,tools,briefs,logs,reports,work}
for f in "$KIT"/bin/*; do [ -f "$f" ] && cp "$f" "$RIG/"; done
for f in "$KIT"/tests/*.sh; do [ -f "$f" ] && cp "$f" "$RIG/tests/"; done
for f in "$KIT"/tools/*.sh "$KIT"/tools/*.py; do [ -f "$f" ] && cp "$f" "$RIG/tools/"; done
for f in "$KIT"/briefs/*; do [ -f "$f" ] && { [ -e "$RIG/briefs/$(basename "$f")" ] || cp "$f" "$RIG/briefs/"; }; done
chmod +x "$RIG"/*.sh "$RIG/rig" "$RIG"/tests/*.sh "$RIG"/tools/*.sh
echo "scripts, tests, tools and example brief copied"

if [ "$SANDBOX" = 1 ]; then
  echo "agents: skipped (--sandbox)"
else
  mkdir -p "$HOME/.claude/agents"
  for f in "$KIT"/agents/*.md; do
    dest="$HOME/.claude/agents/$(basename "$f")"
    if [ ! -e "$dest" ]; then cp "$f" "$dest"; echo "agent installed: $(basename "$f")"
    elif cmp -s "$f" "$dest"; then echo "agent up to date: $(basename "$f")"
    else cp "$f" "$dest.new"; echo "WARNING: $dest differs from the kit's version; the kit's copy was saved as $dest.new"; fi
  done
fi

# ---------------------------------------------------------------- 4. dashboard
say "4. Dashboard (upstream project, cloned and pinned)"
if [ -d "$RIG/observability/.git" ]; then
  echo "already cloned at $RIG/observability"
else
  git clone -q "$DASH_REPO" "$RIG/observability"
  if git -C "$RIG/observability" checkout -q --detach "$DASH_PIN" 2>/dev/null; then
    echo "cloned and pinned to $DASH_PIN"
  else
    echo "WARNING: pinned commit $DASH_PIN not found; using upstream's latest. Run 'rig test' and read docs/safety.md."
  fi
fi

python3 - "$RIG/observability/.claude/hooks/pre_tool_use.py" <<'PY'
import sys
p = sys.argv[1]
s = open(p).read()
old = """        # COMMENTED OUT: Allows worktree command to create .env files automatically
        # if is_env_file_access(tool_name, tool_input):
        #     deny_tool("Access to .env files containing sensitive data is prohibited. Use .env.sample for template files instead")"""
new = """        # ENABLED by the rig installer: upstream had this commented out so its own worktree
        # command could create .env files. The rig does not use that.
        if is_env_file_access(tool_name, tool_input):
            deny_tool("Access to .env files containing sensitive data is prohibited. Use .env.sample for template files instead")"""
if old in s:
    open(p, "w").write(s.replace(old, new))
    print(".env guard: enabled")
elif "        if is_env_file_access(tool_name, tool_input):" in s:
    print(".env guard: already enabled")
else:
    print("WARNING: could not find the .env guard block (upstream changed). The .env check may be OFF; see docs/safety.md")
PY

if command -v bun >/dev/null 2>&1; then
  (cd "$RIG/observability/apps/server" && bun install 2>&1 | tail -1)
  (cd "$RIG/observability/apps/client" && bun install 2>&1 | tail -1)
else
  echo "bun missing: skipped dependency install for the dashboard"
fi

# ---------------------------------------------------------------- 5. practice repo
say "5. Practice repo (throwaway; no company code)"
P="$RIG/practice"
if [ -d "$P/.git" ]; then
  echo "already exists at $P"
else
  mkdir -p "$P"
  cp -r "$KIT"/templates/practice/. "$P"/
  mv "$P/dot-gitignore" "$P/.gitignore"
  git -C "$P" init -q -b main
  git -C "$P" add -A
  git -C "$P" -c user.name="rig" -c user.email="rig@localhost" commit -q -m "Initial practice repo"
  echo "created $P"
fi
bash "$RIG/rig" add "$P" practice

# ---------------------------------------------------------------- 6. shell config
say "6. Shell setup"
if [ "$SANDBOX" = 1 ]; then
  echo "skipped (--sandbox)"
else
  if ! grep -q "RIG-KIT" "$HOME/.bashrc" 2>/dev/null; then
    {
      echo ""
      echo "# RIG-KIT: multi-agent rig (delete this block to remove the shell part)"
      echo "export RIG_HOME=\"$RIG\""
      echo "[ -f \"\$RIG_HOME/env.sh\" ] && . \"\$RIG_HOME/env.sh\""
    } >> "$HOME/.bashrc"
    echo "added a RIG-KIT block to ~/.bashrc"
  else
    echo "$HOME/.bashrc already has the RIG-KIT block"
  fi
  bash "$RIG/fix-launchers.sh" >/dev/null
  echo "the 'rig' command is installed at ~/.local/bin/rig"
fi

# ---------------------------------------------------------------- 7. self-test
say "7. Self-test (guardrail hook, no Claude needed)"
if command -v uv >/dev/null 2>&1; then
  bash "$RIG/tests/selftest-guards.sh" || echo "WARNING: a guardrail check failed; do not use the rig on real code until fixed"
else
  echo "skipped: uv is missing"
fi

say "Done"
cat <<EOF
Next steps:
  1. Open a new Ubuntu terminal (so ~/.bashrc is reloaded), then:   rig help
  2. If you have not yet: run  claude  once, log in, then /exit.
  3. Start the rig:                                                   rig start
  4. Open http://localhost:5173 in your browser to watch the agents.
  5. Windows shortcuts (optional): run windows/install-windows.ps1 in PowerShell.
Read README.md and docs/usage.md first, and docs/safety.md before using it on company code.
EOF
