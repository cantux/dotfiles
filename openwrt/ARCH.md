# ARCH

## 1. Topology

```
internet
   |
home gateway, 192.168.1.254/24, home Wi-Fi
   +-- laptop Wi-Fi: carries both default routes of the laptop
   +-- OpenWrt One wwan: station on the 2.4 GHz radio, DHCP client, NAT
          OpenWrt One lan (br-lan), 192.168.2.1/24, DHCP 192.168.2.100-249
             +-- access point "OpenWrt-One", WPA2/WPA3
             +-- eth1, 1 Gb/s LAN port -- Dell dock RJ45 of the laptop
```

## 2. Router interfaces

An OpenWrt interface is a logical network in `/etc/config/network`, bound to a
device. The router has four, plus `loopback`.

| Interface | Device | Protocol | Role | State on 2026-12-06 |
|---|---|---|---|---|
| `lan` | `br-lan`, a bridge of `eth1` (1 Gb/s LAN port) and `phy0-ap0` (the access point) | Static 192.168.2.1/24. dnsmasq serves DHCP 192.168.2.100-249 and DNS; odhcpd serves IPv6 router advertisements and DHCPv6 for a ULA prefix | The router's own network; firewall zone `lan` | up |
| `wan` | `eth0`, the 2.5 Gb/s WAN port | DHCP client, IPv4 | Wired uplink; firewall zone `wan` | down: no cable |
| `wan6` | `eth0` | DHCPv6 client, IPv6 | IPv6 side of the wired uplink | down: no cable |
| `wwan` | `phy0-sta0`, a station on radio0 (2.4 GHz) | DHCP client, IPv4 | Wireless uplink to the home gateway; firewall zone `wan`, masquerading | up |

1. OpenWrt configures IPv4 and IPv6 of one uplink as two interfaces on the same
   device: `wan` and `wan6` both use `eth0`.
2. `wwan` has no IPv6 counterpart, so the router has no IPv6 uplink. Its
   clients receive only ULA addresses, which do not reach the internet.
3. A cable from the home gateway into the WAN port would bring `wan` up in the
   same subnet as `wwan`, giving two uplinks in 192.168.1.0/24. Use one uplink
   at a time.
4. The 5 GHz radio, radio1, is disabled.
5. radio0 carries both the uplink station and the access point.
   - OpenWrt stops the access point while the station is disconnected,
     authenticating or scanning.
   - It restarts the access point on the station's channel once the station
     connects (Evidence 12).
   - While the home Wi-Fi is unreachable, "OpenWrt-One" is therefore off,
     but the LAN port keeps working.

## 3. Management design

1. The laptop's default routes stay on Wi-Fi. The profile sets
   `ipv4.never-default`, `ipv4.ignore-auto-dns` and `ipv4.ignore-auto-routes`.
2. The profile is saved (`/etc/NetworkManager/system-connections/`) with
   `connection.autoconnect yes`.
   - NetworkManager activates it whenever `enp115s0u2u4` is present with a
     cable: after docking, plugging the cable, resuming and booting.
   - It binds to the adapter name. A dock port that yields another name needs
     `openwrt.sh up NAME`.
   - On another network the adapter takes that network's lease, but never its
     default route or DNS. `openwrt.sh down` frees the adapter for other use.
3. SSH checks the router's host key against `openwrt/known_hosts` under the
   alias `openwrt-one` (`HostKeyAlias`, `StrictHostKeyChecking=yes`), whatever
   address reaches the router. A reflashed router presents a new key, which
   INSTR.md §7 replaces deliberately.
4. Sessions carry keepalives. A network reload on the router resets the LAN
   link and would otherwise leave a session stalled.
5. Backups hold secrets: the Wi-Fi keys, the router's SSH host keys and
   `/etc/shadow`. This repository is public, so it holds only encrypted
   copies.
   - Plaintext stays in `~/.local/share/openwrt/backup`, readable by its owner
     only.
   - The encrypted copies sit in `openwrt/backup/`: gpg symmetric, AES-256,
     S2K SHA-512 with 65 011 712 iterations, with an MDC (Evidence 13).
   - `openwrt/backup/.gitignore` admits only `*.gpg`, and `openwrt.sh backup`
     refuses to write plaintext inside the repository.
   - The scripts read the passphrase from
     `~/.local/share/openwrt/backup-passphrase.cred` (Evidence 16).
     - It is a user-scoped systemd credential, sealed with this laptop's TPM2
       and the host credential key, without PCR binding.
     - It decrypts in any session: over SSH, after a reboot, and without the
       desktop.
   - The GNOME login keyring holds the same passphrase for viewing, under the
     attributes `application dotfiles purpose openwrt-backup`.
     - Passwords and Keys shows it.
     - It unlocks only at the graphical login (Evidence 17).
     - `openwrt.sh seal` copies it into the credential.
   - A cleared TPM, a new motherboard or a reinstall leaves the credential
     unreadable. `openwrt.sh seal` then recreates it from the keyring entry.
     A copy in the owner's password manager remains the only recovery once
     this laptop is lost.
   - `sudo ./sync.sh --decrypt` restores missing plaintext. As root it re-runs
     itself as the invoking user, so that the restored files belong to that
     user.

## 4. Console and bootloader

1. The router's front USB-C port is a USB serial console (Holtek bridge,
   USB ID 04d9:b534, CDC ACM): `/dev/ttyACM0`, 115200 8N1. It does not power
   the board.
2. The console announces itself as an AT-command modem (interface protocol 01),
   so ModemManager probes it by typing AT commands into it.
3. U-Boot 2024.10 status LEDs: all three on = bootloader started (`preboot`);
   white = loading OpenWrt; green = OpenWrt running. Console input during the
   3 s boot-menu countdown stops the boot. Ctrl-C selects "Exit" and leaves the
   prompt `OpenWrt One>`; `run bootcmd` continues the normal boot.
4. During boot, OpenWrt preinit prints "Press the [f] key and hit [enter] to
   enter failsafe mode" on the console.

## 5. Change procedure

Each configuration change made over SSH runs under a rollback timer. The
procedure copies `/etc/config` to `/tmp`, then starts `rollback.sh` with
`setsid`. Unless the change is confirmed, the timer restores the copy and
reboots after 300 s. Confirming means removing `/tmp/rollback.armed` after
verification (INSTR.md §5). LuCI's "Save & Apply" carries its own
confirm-or-revert step.
