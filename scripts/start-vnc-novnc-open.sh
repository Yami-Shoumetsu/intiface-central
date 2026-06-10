#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [ ! -f "$SCRIPT_DIR/start-vnc-novnc.sh" ]; then
  echo "ERROR: missing start-vnc-novnc.sh in $SCRIPT_DIR"
  exit 1
fi

bash "$SCRIPT_DIR/start-vnc-novnc.sh"

NOVNC_PORT=6080

command_exists() {
  command -v "$1" >/dev/null 2>&1
}

open_codespaces_ui() {
  if ! command_exists gh; then
    return 1
  fi

  if gh help codespace >/dev/null 2>&1; then
    if gh codespace ports list >/dev/null 2>&1; then
      echo "Listing Codespaces forwarded ports..."
      gh codespace ports list || true
    fi

    if gh codespace port-forward --port "$NOVNC_PORT" >/dev/null 2>&1; then
      echo "Created local port forwarding for noVNC on port $NOVNC_PORT."
      return 0
    fi
  fi

  return 1
}

if open_codespaces_ui; then
  echo "If needed, open the forwarded port in Codespaces using the Ports panel." 
else
  cat <<EOF
Could not automatically open Codespaces port forwarding.

Please do one of these:
  1) Use the Codespaces Ports panel and forward port $NOVNC_PORT.
  2) If you have GitHub CLI support, run this manually:
       gh codespace ports list
       gh codespace port-forward --port $NOVNC_PORT

Then open the forwarded browser URL for port $NOVNC_PORT.
EOF
fi
