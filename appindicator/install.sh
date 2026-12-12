#!/usr/bin/env bash
set -euo pipefail

PACKAGE=gnome-shell-extension-appindicator
UUID=appindicatorsupport@rgcjonas.gmail.com
QUOTED_UUID="'$UUID'"

enabled_list="$(gsettings get org.gnome.shell enabled-extensions)"

if [ "${1:-}" = "--undo" ]; then
  enabled_list="${enabled_list//", $QUOTED_UUID"/}"
  enabled_list="${enabled_list//"$QUOTED_UUID, "/}"
  enabled_list="${enabled_list//"$QUOTED_UUID"/}"
  gsettings set org.gnome.shell enabled-extensions "$enabled_list"
  sudo dnf remove -y "$PACKAGE"
  echo "Undone."
  exit 0
fi

if ! rpm -q "$PACKAGE" >/dev/null; then
  sudo dnf install -y "$PACKAGE"
fi
if [[ "$enabled_list" != *"$QUOTED_UUID"* ]]; then
  if [ "$enabled_list" = "@as []" ]; then
    gsettings set org.gnome.shell enabled-extensions "[$QUOTED_UUID]"
  else
    gsettings set org.gnome.shell enabled-extensions "${enabled_list%]}, $QUOTED_UUID]"
  fi
fi
gsettings get org.gnome.shell enabled-extensions
echo "Log out and in to load the extension."
