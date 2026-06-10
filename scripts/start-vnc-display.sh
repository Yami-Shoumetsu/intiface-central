#!/usr/bin/env bash
set -euo pipefail

export DISPLAY=":99"

command_exists() {
  command -v "$1" >/dev/null 2>&1
}

install_deps() {
  if command_exists apt-get; then
    echo "Installing required packages..."
    sudo apt-get update
    sudo apt-get install -y xvfb x11vnc fluxbox
  else
    echo "ERROR: apt-get not found. Please install xvfb, x11vnc, and fluxbox manually."
    exit 1
  fi
}

if ! command_exists Xvfb || ! command_exists x11vnc || ! command_exists fluxbox; then
  install_deps
fi

start_background() {
  local name="$1"
  local cmd="$2"
  local pid
  pid=$(pgrep -f "$cmd" || true)
  if [ -z "$pid" ]; then
    echo "Starting $name..."
    bash -lc "$cmd" >/tmp/${name}.log 2>&1 &
    sleep 2
  else
    echo "$name already running (pid=$pid)"
  fi
}

start_background "xvfb" "Xvfb :99 -screen 0 1920x1080x24 -ac"
start_background "fluxbox" "fluxbox"
start_background "x11vnc" "x11vnc -display :99 -nopw -forever -shared -rfbport 5901"

cat <<EOF
VNC/X11 display is ready.
  DISPLAY=$DISPLAY
  VNC port=5901

Forward port 5901 from the Codespace to your local machine,
then connect with a VNC client to localhost:5901.

To launch Flutter on the virtual display:
  export DISPLAY=$DISPLAY
  flutter pub get
  flutter run -d linux
EOF
