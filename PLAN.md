# PLAN

## Goal

Steam's window close button hides the Steam client and leaves it running.
GNOME Shell 49.10 on this machine runs no tray host: no program owns
`org.kde.StatusNotifierWatcher` on the session bus, so the hidden client shows
no icon. Install and enable the GNOME Shell extension "AppIndicator and
KStatusNotifierItem Support" from EPEL (`gnome-shell-extension-appindicator`
61-1.el10_2), tracked on branch `centos_xps_9700` under `appindicator/`, so
that status icons appear in the top bar.

## Units

| # | Unit | Check that shows it done | State |
|---|---|---|---|
| 1 | `appindicator/install.sh` (install, enable, `--undo`) with `README.md` and `WORKLOG.md` | `bash -n appindicator/install.sh` passes | done |
| 2 | Package installed and extension enabled | `rpm -q gnome-shell-extension-appindicator` prints `gnome-shell-extension-appindicator-61-1.el10_2.noarch`; `gsettings get org.gnome.shell enabled-extensions` lists `appindicatorsupport@rgcjonas.gmail.com` | done |
| 3 | `MAP.md`, `ARCH.md`, `INSTR.md`, `EVIDENCE_INSPIRATION_REFERENCE.md`; root `README.md` section and `WORKLOG.md` entry | Every path that `appindicator/MAP.md` names exists | done |
| 4 | Extension active after the owner logs out and in | `gnome-extensions info appindicatorsupport@rgcjonas.gmail.com` prints `State: ACTIVE`; `org.kde.StatusNotifierWatcher` has an owner on the session bus; a hidden Steam shows its icon in the top bar | open |
