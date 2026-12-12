# appindicator

GNOME Shell 49 on this machine has no tray: no program owns
`org.kde.StatusNotifierWatcher` on the session bus. Steam's window close button
hides the Steam client and leaves it running, so a hidden Steam shows nothing
on screen. The GNOME Shell extension "AppIndicator and KStatusNotifierItem
Support" adds tray icons to the top bar.

Install once:

    ~/Projects/dotfiles/appindicator/install.sh

The script asks for the sudo password, installs the EPEL package
`gnome-shell-extension-appindicator`, and enables the extension. Then log out
and in.

Check: `gnome-extensions info appindicatorsupport@rgcjonas.gmail.com` prints
`State: ACTIVE`.
Remove: `install.sh --undo`.

INSTR.md lists the checks, the test and the debugging steps; ARCH.md describes
the design.
