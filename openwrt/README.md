# OpenWrt One router

The OpenWrt One (OpenWrt 24.10.0-rc2) joins the home Wi-Fi as a client and
routes its own network, 192.168.2.0/24, to the internet. This laptop manages it
through the Dell dock's RJ45 port, cabled to the router's 1 Gb/s LAN port.

Connect, then log in:

    ~/Projects/dotfiles/openwrt/openwrt.sh up
    ~/Projects/dotfiles/openwrt/openwrt.sh ssh

Web interface after `up`: http://192.168.2.1. Root has no password, by the
owner's decision of 2026-12-06.

`up` saves a NetworkManager profile that takes an address from the router but
no default route and no DNS server, so the laptop's own traffic stays on Wi-Fi.
NetworkManager activates the profile by itself whenever the adapter has a cable:
after docking, plugging the cable, resuming and booting. `down` removes the
profile.

Configuration backups stay as plaintext in `~/.local/share/openwrt/backup`.
Only gpg-encrypted copies enter this public repository, in `backup/`.
`sudo ./sync.sh --decrypt` restores them, using a passphrase from the GNOME
keyring, sealed with this laptop's TPM so that it also works over SSH
(INSTR.md §4).

INSTR.md lists every command, including the serial console, recovery and the
Wi-Fi passphrase. ARCH.md describes the router's interfaces and the design.
