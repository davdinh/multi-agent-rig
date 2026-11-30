#!/usr/bin/env bash
# Sourced by every rig script. Sets PATH and the TLS settings the tools need.
# Do not run it directly.
#
# If your network re-signs HTTPS traffic with a company certificate, trust that
# certificate in Ubuntu (see docs/troubleshooting.md, "TLS / proxy errors") and,
# for Bun and Node, put this line in ~/.bashrc:
#     export RIG_CA_CERT=/usr/local/share/ca-certificates/<your-company-root-ca>.crt

RIG_HOME="${RIG_HOME:-$HOME/rig}"
export RIG_HOME
export PATH="$HOME/.local/bin:$HOME/.bun/bin:$PATH"
export UV_SYSTEM_CERTS=1
export CLAUDE_HOOKS_LOG_DIR="$RIG_HOME/logs"
if [ -f /etc/ssl/certs/ca-certificates.crt ]; then
  export SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt
fi
if [ -n "${RIG_CA_CERT:-}" ] && [ -f "$RIG_CA_CERT" ]; then
  export NODE_EXTRA_CA_CERTS="$RIG_CA_CERT"
fi
