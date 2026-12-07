# EVIDENCE, INSPIRATION, REFERENCE

Read on 2026-12-06. OpenWrt citations are pinned to commit
`eaf102806d05a40940e08dac7455083557966be4`.

## Evidence

| # | Source | Supports |
|---|---|---|
| 1 | OpenWrt, `target/linux/mediatek/filogic/base-files/etc/board.d/02_network` lines 201-202 | OpenWrt One: `lan` on `eth1`, `wan` on `eth0` |
| 2 | OpenWrt, `target/linux/mediatek/dts/mt7981b-openwrt-one.dts` lines 13-16, 21, 126-132, 138-151 | Status LEDs, console UART0 at 115200, GPIO watchdog, `eth0` = 2.5 Gb/s external PHY, `eth1` = internal 1 Gb/s PHY |
| 3 | OpenWrt, `package/base-files/files/bin/config_generate` line 183 | Default LAN address 192.168.1.1 |
| 4 | OpenWrt, `package/base-files/files/sbin/sysupgrade` lines 105-107 | `sysupgrade -b -` writes the backup archive to standard output |
| 5 | OpenWrt, `package/boot/uboot-mediatek/patches/453-add-openwrt-one.patch` (environment) | LED states, boot-menu countdown, `bootcmd` |
| 6 | U-Boot v2024.10, `cmd/bootmenu.c` lines 121 and 370-373; `common/menu.c` | Ctrl-C selects "Exit"; no letter or digit shortcuts in this version |
| 7 | Banana Pi, OpenWrt One. https://docs.banana-pi.org/en/OpenWRT-One/BananaPi_OpenWRT-One | 15 V USB-PD power; USB-C console through a Holtek HT42B534-2; NAND/NOR boot switch |
| 8 | NetworkManager, `nm-settings-nmcli(5)`: `ipv4.never-default`, `ipv4.ignore-auto-dns`, `ipv4.may-fail` (lines 2983-2990), `ipv4.dhcp-timeout` (lines 2771-2774); `nmcli(1)`: `connection add save no`; NetworkManager 1.58.0, `nm-settings-nmcli(5)` rendered at 100 columns: `connection.autoconnect` (lines 49-74), `connection.autoconnect-retries` (lines 99-110: default 4 tries, then a new attempt after a timeout) | The management profile's properties; automatic activation |
| 9 | OpenSSH, `ssh_config(5)`, `HostKeyAlias` (lines 679-684) | One host-key entry for every address of the router |
| 10 | RFC 5227 §2.1.1; RFC 4861 §7.2.3 | ARP Probe without a local address; a Neighbor Solicitation creates a STALE neighbour entry (discovery of a silent router) |
| 11 | OpenWrt router, `/sbin/wifi` lines 9 and 268; `/www/luci-static/resources/view/network/wireless.js` | `wifi reload`; the LuCI labels Interface Configuration, Wireless Security, Key |
| 12 | OpenWrt router (24.10.0-rc2): `/usr/share/hostap/wpa_supplicant.uc` `iface_hostapd_notify` (lines 313-337); `/usr/share/hostap/hostapd.uc` `apsta_state` (line 837); `logread` of the boot of 2026-12-06 | Station states DISCONNECTED, AUTHENTICATING and SCANNING stop the access point on the same radio; COMPLETED restarts it on the station's frequency. The station associated 21.5 s after kernel start, and the access point link came up after the station connected. |
| 13 | GnuPG 2.4.5 (`gpg --dump-options`; `--list-packets` of a test file); RFC 4880 §9.2 (algorithm 9 = AES-256) and §9.4 (algorithm 10 = SHA-512), https://www.rfc-editor.org/rfc/rfc4880 | `--symmetric --cipher-algo AES256 --s2k-mode 3 --s2k-digest-algo SHA512 --s2k-count 65011712` gives a symkey packet with cipher 9, s2k 3, hash 10, count 65011712, and an encrypted data packet with `mdc_method: 2`. `--pinentry-mode loopback --passphrase-fd 0` reads the passphrase from standard input; `--no-symkey-cache` keeps it out of gpg-agent's cache. |
| 14 | libsecret 0.21.2, `tool/secret-tool.c`, https://gitlab.gnome.org/GNOME/libsecret/-/blob/0.21.2/tool/secret-tool.c | `store` reads the secret from standard input when that is not a terminal (lines 330-333), and prompts otherwise (line 289). Without `--collection` it stores into the default collection, the Login keyring. `lookup` writes the secret without a trailing newline unless standard output is a terminal (line 201). |
| 15 | `gh repo view cantux/dotfiles --json visibility` (2026-12-07): `PUBLIC` | Plaintext backups must never enter this repository |
| 16 | systemd 257 (`systemd-creds --help`: `--user`, `--tpm2-pcrs=`); `systemd-analyze has-tpm2`: yes (firmware, driver, system, subsystem, libraries); `/run/systemd/io.systemd.Credentials`, mode 0666. Test of 2026-12-07 from `env -i` (no session bus, no display): a user-scoped credential returned the identical dummy secret, and a wrong `--name` was refused | The sealed passphrase needs no desktop session, keyring or prompt |
| 17 | `/etc/pam.d/gdm-password` lines 3, 10 and 18 load `pam_gnome_keyring.so`; `/etc/pam.d/sshd` does not. Every session of the user shares `/run/user/1000/bus` | The GNOME keyring unlocks only at the graphical login. Over SSH it answers only while a desktop session has unlocked it |

## Inspiration

1. The rollback timer follows the confirm-or-revert step of LuCI's
   "Save & Apply" and the `commit confirmed` command of Junos.
