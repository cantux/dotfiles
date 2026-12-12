#!/usr/bin/env bash
set -euo pipefail

PACKAGE=gnome-shell-extension-appindicator
UUID=appindicatorsupport@rgcjonas.gmail.com

if [ "${1:-}" = "--undo" ]; then
  gnome-extensions disable "$UUID"
  sudo dnf remove -y "$PACKAGE"
  echo "Undone."
  exit 0
fi

if ! rpm -q "$PACKAGE" >/dev/null; then
  sudo dnf install -y "$PACKAGE"
fi
gnome-extensions enable "$UUID"
gsettings get org.gnome.shell enabled-extensions
echo "Log out and in to load the extension."
