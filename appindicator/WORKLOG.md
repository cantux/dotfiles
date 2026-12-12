# WORKLOG

2026-12-11

1. The user asked whether Steam runs in the background. Steam is the Canonical
   snap `steam` 1.0.0.87, revision 289. Before 21:22 no process matched
   `steam` in its command line or in its cgroup path.
2. The user then started and quit Steam twice. The user's systemd journal
   records the scopes `snap.steam.steam-<uuid>.scope` from 21:22:28 to 21:23:11
   and from 21:23:13 to 21:23:34. In both runs `logs/webhelper.txt` records
   the Steam menu opening (`contextmenu_1_uid0-'Steam Root': WasHidden 0`, at
   21:23:06 and 21:23:24) before the shutdown. Steam > Exit therefore ended
   every process.
3. Each run left two 25 MiB POSIX shared-memory segments (`u1000-Shm_*`) in
   `/dev/shm/snap.steam/`; `lsof` found no process holding them. With no Steam
   process present, `rm` deleted the six files there, and `Shmem` in
   `/proc/meminfo` fell from 719,504 kB to 615,036 kB.
4. The user started Steam a third time (scope from 21:34:15) and closed the
   window with the close button. At 21:35 the scope was still active: 17
   processes, 134 tasks, 875,995,136 bytes of memory. `connection_log.txt`
   records no `LogOff()`, and `_NET_CLIENT_LIST` holds no Steam window. The
   session bus has no owner for `org.kde.StatusNotifierWatcher`, so nothing on
   screen shows the running client.
5. The user asked for the AppIndicator extension. `dnf download` fetched
   `gnome-shell-extension-appindicator-61-1.el10_2.noarch.rpm` from EPEL;
   `rpm -K` reports "digests signatures OK". Its `metadata.json` declares
   `shell-version` 45 to 49 and UUID `appindicatorsupport@rgcjonas.gmail.com`;
   `gnome-shell --version` prints 49.10.
6. Decision: install the EPEL package system-wide with dnf rather than the
   user copy from extensions.gnome.org, because dnf updates it together with
   GNOME Shell and EPEL signs it. Placement: branch `centos_xps_9700`, because
   the need comes from Steam on this machine.
7. Unit 1: `install.sh` (install, enable, `--undo`) and `README.md`. Check:
   `bash -n install.sh` passes.
8. Unit 2. `sudo` requires a password, and this session has no terminal, so
   `pkexec dnf install -y gnome-shell-extension-appindicator` ran through the
   GNOME polkit dialog. dnf installed the extension 61-1.el10_2 together with
   `libappindicator-gtk3` 12.10.1-7.el10_0 and `libdbusmenu` plus
   `libdbusmenu-gtk3` 16.04.0-32.el10.
9. `gnome-extensions enable` failed with exit status 2: "Extension
   “appindicatorsupport@rgcjonas.gmail.com” does not exist". The tool asks the
   running GNOME Shell, and `gnome-extensions info` gave the same answer before
   and after the call. Change: `install.sh` now appends the UUID to the
   GSettings key `org.gnome.shell enabled-extensions` itself, and `--undo`
   removes it from there. New `test_install.sh` runs `install.sh` against stub
   `gsettings`, `rpm` and `sudo` commands: 8 of 8 list cases pass (3 install,
   5 undo).
10. `install.sh` found the package present, skipped dnf, and set the key to
    `['background-logo@fedorahosted.org', 'appindicatorsupport@rgcjonas.gmail.com']`.
    Check: `rpm -q` prints
    `gnome-shell-extension-appindicator-61-1.el10_2.noarch`, and the key lists
    the UUID. The running Shell has not loaded the extension: `gnome-extensions
    info` reports it as nonexistent, and the session bus has no owner for
    `org.kde.StatusNotifierWatcher`.
11. Unit 3: `MAP.md`, `ARCH.md`, `INSTR.md`, `EVIDENCE_INSPIRATION_REFERENCE.md`,
    the closing pointer line of `README.md`, and the root `README.md` section
    "Dell XPS 17 9700: tray icons (AppIndicator)". Check: all 11 paths that
    `MAP.md` names exist, and the root section heading occurs once.
