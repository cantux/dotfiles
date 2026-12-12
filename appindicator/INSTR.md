# INSTR

## Install

1. Run `~/Projects/dotfiles/appindicator/install.sh`. When the package is
   missing, the script runs `sudo dnf install -y
   gnome-shell-extension-appindicator`, which asks for the sudo password.
   Without a terminal, for example in an agent session, run `pkexec dnf install
   -y gnome-shell-extension-appindicator` first: the GNOME polkit dialog asks
   for the password, and `install.sh` then skips dnf.
2. The script appends `appindicatorsupport@rgcjonas.gmail.com` to
   `org.gnome.shell enabled-extensions` and prints the key.
3. Log out and in. GNOME Shell discovers the extension at login.

A repeated run leaves the system as the first run left it.

## Verify

1. `rpm -q gnome-shell-extension-appindicator` prints
   `gnome-shell-extension-appindicator-61-1.el10_2.noarch` or a later version.
2. `gsettings get org.gnome.shell enabled-extensions` lists
   `appindicatorsupport@rgcjonas.gmail.com`.
3. After the login, `gnome-extensions info
   appindicatorsupport@rgcjonas.gmail.com` prints `State: ACTIVE`.
4. After the login, `busctl --user list | grep org.kde.StatusNotifierWatcher`
   prints one line: the watcher that the extension owns.
5. Start Steam and close its window with the close button: the Steam icon
   stays in the top bar.

## Test

`~/Projects/dotfiles/appindicator/test_install.sh` runs `install.sh` against
stub `gsettings`, `rpm` and `sudo` commands in a temporary directory, so it
changes neither the real key nor the packages. It prints one PASS or FAIL line
per case and exits with status 0 only when all eight cases pass.

## Debug

1. After the login, `gnome-extensions info` still prints "doesn't exist": check
   that
   `/usr/share/gnome-shell/extensions/appindicatorsupport@rgcjonas.gmail.com/metadata.json`
   exists and that its `shell-version` lists the major version that
   `gnome-shell --version` prints.
2. `State: ERROR` or `State: OUT OF DATE`: `journalctl -b _COMM=gnome-shell |
   grep -i appindicator` shows the Shell's messages about the extension.
3. `State: INACTIVE`: the key lacks the UUID, or `gsettings get org.gnome.shell
   disable-user-extensions` prints `true`.
4. A program shows no icon: `busctl --user get-property
   org.kde.StatusNotifierWatcher /StatusNotifierWatcher
   org.kde.StatusNotifierWatcher RegisteredStatusNotifierItems` lists the
   registered items. A program absent from that list has not registered with
   the watcher.

## Undo

`~/Projects/dotfiles/appindicator/install.sh --undo` removes the UUID from
`org.gnome.shell enabled-extensions` and runs `sudo dnf remove -y
gnome-shell-extension-appindicator`.
