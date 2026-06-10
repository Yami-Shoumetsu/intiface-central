#!/usr/bin/env bash
set -euo pipefail

export DISPLAY=":99"
VNC_PORT=5901
NOVNC_PORT=6080
NOVNC_DIR="/tmp/novnc"

command_exists() {
  command -v "$1" >/dev/null 2>&1
}

install_deps() {
  if command_exists apt-get; then
    echo "Installing required packages..."
    sudo apt-get update
    sudo apt-get install -y xvfb x11vnc fluxbox git python3 python3-pip
  else
    echo "ERROR: apt-get not found. Please install xvfb, x11vnc, fluxbox, git, python3, and python3-pip manually."
    exit 1
  fi
}

if ! command_exists Xvfb || ! command_exists x11vnc || ! command_exists fluxbox || ! command_exists git || ! command_exists python3 || ! command_exists pip3; then
  install_deps
fi

if [ ! -d "$NOVNC_DIR" ]; then
  echo "Cloning noVNC into $NOVNC_DIR..."
  git clone https://github.com/novnc/noVNC.git "$NOVNC_DIR"
fi

if ! python3 -m pip show websockify >/dev/null 2>&1; then
  echo "Installing websockify Python package..."
  python3 -m pip install --user websockify
fi

start_background() {
  local name="$1"
  local cmd="$2"
  if pgrep -f "$cmd" >/dev/null 2>&1; then
    echo "$name already running"
  else
    echo "Starting $name..."
    bash -lc "$cmd" >/tmp/${name}.log 2>&1 &
    sleep 2
  fi
}

start_background "xvfb" "Xvfb :99 -screen 0 1920x1080x24 -ac"
start_background "fluxbox" "fluxbox"
start_background "x11vnc" "x11vnc -display :99 -nopw -forever -shared -rfbport $VNC_PORT"
start_background "novnc" "bash $NOVNC_DIR/utils/novnc_proxy --vnc localhost:$VNC_PORT --listen $NOVNC_PORT"

wait_for_port() {
  local port="$1"
  local retries=10
  local count=0
  while [ $count -lt $retries ]; do
    if ss -ltnp 2>/dev/null | grep -q ":$port"; then
      return 0
    fi
    sleep 1
    count=$((count + 1))
  done
  return 1
}

if wait_for_port "$NOVNC_PORT"; then
  echo "noVNC proxy is listening on port $NOVNC_PORT"
else
  echo "ERROR: noVNC proxy did not start listening on port $NOVNC_PORT" >&2
  echo "Check /tmp/novnc.log and /tmp/x11vnc.log for details." >&2
  exit 1
fi

cat <<EOF
noVNC is running.
  VNC display: $DISPLAY
  VNC port: $VNC_PORT
  Browser URL: http://localhost:$NOVNC_PORT/

In GitHub Codespaces, forward port $NOVNC_PORT, then open that forwarded address in your browser.

To launch Flutter on the virtual display:
  export DISPLAY=$DISPLAY
  flutter pub get
  flutter run -d linux
EOF
