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
