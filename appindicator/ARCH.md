# ARCH

## Terms

- *Status icon*: an icon through which a running program shows its state and
  offers a menu, independent of its windows.
- *StatusNotifierItem* (SNI): the D-Bus protocol for status icons that
  freedesktop.org documents (EVIDENCE_INSPIRATION_REFERENCE.md, external 1). A
  program that shows a status icon is an *item*.
- *Watcher*: the owner of the bus name `org.kde.StatusNotifierWatcher`; items
  register with it.
- *Host*: the program that draws the registered items; here, GNOME Shell's top
  bar through the extension.
- *Legacy tray icon*: an icon of the X11 XEmbed system-tray protocol, which
  predates SNI.
- *The extension*: "AppIndicator and KStatusNotifierItem Support", UUID
  `appindicatorsupport@rgcjonas.gmail.com`, version 61, from the EPEL package
  `gnome-shell-extension-appindicator` 61-1.el10_2.

## Components

1. GNOME Shell 49.10 contains no watcher and no host. Before the extension, the
   session bus had no owner for `org.kde.StatusNotifierWatcher` (WORKLOG item
   4).
2. The extension runs inside GNOME Shell. It owns
   `org.kde.StatusNotifierWatcher`, accepts item registrations, and draws each
   item in the top bar. Its `metadata.json` states: "Adds AppIndicator,
   KStatusNotifierItem and legacy Tray icons support to the Shell".
3. GNOME Shell discovers extensions at login. For an extension installed after
   the login, the running Shell answers "does not exist" (WORKLOG item 9).
4. `install.sh` performs two steps: dnf places the extension under
   `/usr/share/gnome-shell/extensions/`, and the script writes the UUID into
   `org.gnome.shell enabled-extensions`. At the next login GNOME Shell discovers
   the extension and enables it, because the key lists its UUID.

## Purpose

Steam's window close button hides the main window and keeps the client running
and signed in (WORKLOG item 4). Without a host, nothing on screen shows such a
client. The extension gives it a place for its status icon. Steam > Exit and
`steam -shutdown` (EVIDENCE_INSPIRATION_REFERENCE.md, external 3) end the
client.

## Invariants

1. After `install.sh`, `enabled-extensions` lists the UUID exactly once; a
   repeated run leaves the key unchanged (`test_install.sh`, case 3).
2. `install.sh --undo` removes the UUID from the key and keeps the other
   entries in their order (cases 4 to 8).
3. `install.sh` calls dnf only when `rpm -q` reports the package missing, so a
   repeated run asks for no password.

## Trade-offs

1. EPEL package versus extensions.gnome.org. dnf updates the package with the
   rest of the system, and EPEL signs it (`rpm -K`: "digests signatures OK").
   extensions.gnome.org installs a user copy under
   `~/.local/share/gnome-shell/extensions/` without root. The EPEL route needs
   root once.
2. GSettings write versus `gnome-extensions enable`. The tool requires that the
   running Shell knows the extension, which holds only after a login. Writing
   the key works at any time, at the cost of one string edit in `install.sh`
   (WORKLOG item 9).
3. Branch `centos_xps_9700` rather than `centos`: Steam runs on this machine,
   and a CentOS machine without status-icon programs gains nothing.
4. Cost: four packages (the extension, `libappindicator-gtk3`, `libdbusmenu`,
   `libdbusmenu-gtk3`) and one extension running inside GNOME Shell.
