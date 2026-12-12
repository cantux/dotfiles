# EVIDENCE, INSPIRATION, REFERENCE

## Primary sources (checked on this machine)

1. `metadata.json` of the extension, in
   `gnome-shell-extension-appindicator-61-1.el10_2.noarch.rpm` from EPEL 10
   (`rpm -K`: "digests signatures OK"): UUID, `shell-version` 45 to 49,
   description, upstream URL.
2. `rpm -qp --requires` of the same file: `gnome-shell >= 3.14.0`,
   `libappindicator-gtk3`.
3. `gnome-extensions` from `gnome-shell-49.10-4.el10.x86_64`: `enable` exits
   with status 2 for an extension that the running Shell has not discovered
   (WORKLOG item 9).
4. Steam client logs in `~/snap/steam/common/.local/share/Steam/logs/`:
   `webhelper.txt` (menu and window events), `connection_log.txt`
   (`LogOff()`), `console-linux.txt` (`Shutdown`). The systemd journal records
   the scopes `snap.steam.steam-<uuid>.scope`.

## External sources

1. freedesktop.org, "StatusNotifierItem" specification: the item, watcher and
   host roles, and the bus name `org.kde.StatusNotifierWatcher`.
   https://www.freedesktop.org/wiki/Specifications/StatusNotifierItem/
2. Upstream repository of the extension, the `url` field of its
   `metadata.json`: https://github.com/ubuntu/gnome-shell-extension-appindicator
3. Valve Developer Community, "Command line options (Steam)": `-shutdown`
   "Shuts down (exits) Steam."
   https://developer.valvesoftware.com/wiki/Command_line_options_%28Steam%29
4. steam(6) manual page: "Exit Steam: steam -shutdown".
   https://www.mankier.com/6/steam

## Inspiration

1. The topics `windows_partition/` and `io_uring/` of this repository: one
   `install.sh` with an `--undo` branch, and the same set of documents.
2. Test doubles: `test_install.sh` replaces `gsettings`, `rpm` and `sudo` with
   stub commands earlier in `PATH`, so the test exercises the real
   `install.sh` without changing the system.
