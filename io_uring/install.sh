#!/usr/bin/env bash
set -euo pipefail

FILE=90-dotfiles-io-uring.conf
TARGET="/etc/sysctl.d/$FILE"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [ "${1:-}" = "--undo" ]; then
  sudo rm -f "$TARGET"
  sudo sysctl -w kernel.io_uring_disabled=2
  sudo sysctl -w kernel.io_uring_group=-1
  exit 0
fi

sudo install -m 0644 "$SCRIPT_DIR/$FILE" "$TARGET"
sudo sysctl -p "$TARGET"
sysctl kernel.io_uring_disabled kernel.io_uring_group
