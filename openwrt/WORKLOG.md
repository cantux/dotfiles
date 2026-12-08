# WORKLOG

## 2026-12-06 — First setup

The full record is in the archived project
`~/.local/share/openwrt/openwrt_uplink-2026-12-07.tar.gz` (its WORKLOG.md;
not in git). Summary:

1. The router was cabled to the Dell dock's RJ45 port but transmitted nothing:
   0 frames received in 68 minutes, while its PHY held a 1000 Mb/s link.
2. The bootloader sat at its prompt. Ctrl-C on the serial console answered
   `OpenWrt One>`, and `run bootcmd` booted OpenWrt 24.10.0-rc2.
3. Found: LAN 192.168.1.2/24 (the home subnet) with DHCP off; an open access
   point attached to the uplink interface `wwan`, which kept `wwan` down; a
   working 2.4 GHz station to the home Wi-Fi.
4. Changed under a 300 s rollback timer: LAN 192.168.2.1/24 with DHCP; access
   point "OpenWrt-One" with WPA2/WPA3 on `lan`. Verified: `wwan` holds a lease
   from the home gateway; the router reaches 1.1.1.1 and resolves names; a LAN
   client reaches the internet through NAT (router conntrack entry).
5. Owner's decisions: the root password stays empty for now; the management
   notes live in this directory.
6. `openwrt.sh` tested against the router. `up` gave 192.168.2.170/24 while
   the route of 1.1.1.1 stayed on `wlp0s20f3`. `ssh` verified the host key by
   its alias. `backup` wrote an archive outside the repository and refused a
   directory inside it. `console` read the serial line.

## 2026-12-07 — web interface unreachable after re-docking

1. Symptom: http://192.168.2.1 timed out; `ip route get 192.168.2.1` named
   `wlp0s20f3`, and the dock adapter had no address.
2. Cause, from the journal:
   - the Thunderbolt dock disconnected at 2026-12-06 21:26:01 and returned at
     23:03:20;
   - NetworkManager then left `enp115s0u2u4` disconnected, because the
     `openwrt-mgmt` profile has autoconnect off.

   The router stayed up and answered ping on 192.168.1.166.
3. Remedy: `./openwrt.sh up` restored 192.168.2.170/24, the web interface
   answered HTTP 200, and both default routes stayed on `wlp0s20f3`.
4. INSTR.md §1 item 5 now names the symptom. §3 begins with the laptop-side
   checks.

## 2026-12-07 — saved profile with automatic activation

1. Request: make the management link permanent, and start it automatically
   when the cable or the dock connects.
2. Change in `openwrt.sh` `link_up`: drop `save no`, and set
   `connection.autoconnect yes`. The other settings stay the same. Automatic
   activation is NetworkManager's own mechanism, so no udev rule or
   dispatcher script is needed.
3. Result: `/etc/NetworkManager/system-connections/openwrt-mgmt.nmconnection`
   with autoconnect `yes`, bound to `enp115s0u2u4`.
   - Address 192.168.2.170/24; http://192.168.2.1 answers HTTP 200.
   - `ip route get 192.168.2.1` names `enp115s0u2u4`. The IPv4 and IPv6
     default routes stay on `wlp0s20f3`, and the adapter has no DNS server.
4. Not yet observed: re-activation after a physical unplug and re-plug.

## 2026-12-07 — behaviour across a router power cycle

1. Question: does the router rejoin the home Wi-Fi by itself after a shutdown?
2. Router state: no pending uci changes. Started at boot: network, wpad,
   dnsmasq, firewall, dropbear, uhttpd, odhcpd and sysntpd. DHCP leases live
   in `/tmp/dhcp.leases`.
3. Boot log of 2026-12-06: the station associated 21.5 s after kernel start.
   The router's clock read 2025-11-24 until NTP corrected it.
4. The access point follows the station on radio0 (Evidence 12). This is
   recorded in ARCH.md §2 item 5 and INSTR.md §8.
5. Not yet observed: a cold boot with the current configuration. The
   repeater configuration was applied live, after the last boot.

## 2026-12-07 — backups moved; first-setup project archived

1. Request: remove `~/Downloads/openwrt_uplink` once nothing remains only
   there.
2. `openwrt.sh backup` now writes to `~/.local/share/openwrt/backup` by
   default, with umask 077. Tests:
   - a fresh archive, `openwrt-one-2026-12-07-133504.tar.gz`, mode 0600;
   - a directory inside this repository is refused;
   - two arguments give the usage error.
3. The earlier archives were copied there with mode 0600; their SHA-256 is
   unchanged. The project directory is archived as
   `~/.local/share/openwrt/openwrt_uplink-2026-12-07.tar.gz`:
   - SHA-256 11086151265d41e41329c709e932d0c1cefbc6b81b2a270b46f04e29674367cf;
   - 148 files; an extracted copy matched the directory.
4. Correction: the commit "openwrt: power cycle behaviour; the access point
   follows the uplink station on radio0" first named the home SSID, contrary
   to the exclusion rule of 2026-12-06. It was amended before any push.
5. The owner confirmed. `~/Downloads/openwrt_uplink` was deleted after the
   archive's SHA-256 passed a second check.

## 2026-12-07 — encrypted backups in the repository

1. Decision (owner): the repository holds gpg-encrypted copies of the
   configuration backups, and the plaintext stays local. This supersedes, for
   encrypted files only, the exclusion of configuration backups recorded on
   2026-12-06. The repository is public (Evidence 15).
2. `openwrt.sh` gains `encrypt` and `decrypt`; `backup` encrypts every new
   archive in the default directory. The passphrase comes from the GNOME
   keyring through `secret-tool lookup application dotfiles purpose
   openwrt-backup`. `sync.sh --decrypt` calls `openwrt.sh decrypt`. As root,
   `decrypt` re-runs itself as `SUDO_USER` through `runuser`, with that
   user's session bus, so that it can reach the keyring.
3. `openwrt/backup/.gitignore` admits only `*.gpg`.
4. Sandbox test, with a stub `secret-tool` and a dummy archive (no real
   secret involved):
   - encrypt → decrypt returns an identical archive with mode 0600, and a
     second encrypt skips existing copies;
   - a missing or empty keyring entry stops `encrypt` before any file is
     written;
   - a wrong passphrase stops `decrypt` without leaving plaintext behind;
   - packet listing: AES-256, S2K SHA-512 with 65 011 712 iterations, and an
     MDC.
5. Pending on the owner:
   - create the keyring entry (INSTR.md §4 item 1) and copy the passphrase
     into a password manager;
   - then run `openwrt.sh encrypt` for the three existing archives.
   Not yet run: `sudo ./sync.sh --decrypt`, which needs the sudo password.

## 2026-12-07 — passphrase sealed with the TPM, so that decryption works over SSH

1. Finding: the GNOME keyring unlocks only at the graphical login (Evidence
   17). An SSH key login never unlocks it, so over SSH `--decrypt` worked only
   while a desktop session was logged in.
2. Decision (owner): the scripts read a TPM-sealed copy of the passphrase,
   and the keyring entry stays for viewing.
3. `openwrt.sh seal` stores the keyring passphrase with
   `systemd-creds --user --tpm2-pcrs= encrypt --name=openwrt-backup` in
   `~/.local/share/openwrt/backup-passphrase.cred` (mode 0600). It then checks
   that the stored copy matches the keyring entry. `read_passphrase` now uses
   `systemd-creds --user decrypt`.
4. Run 2026-12-07:
   - `seal` succeeded, and the credential and the keyring entry hold
     identical secrets (compared by hash);
   - `encrypt` from `env -i` (no session bus) wrote the three
     `openwrt/backup/*.tar.gz.gpg`, each verified by decryption;
   - `sync.sh --decrypt` from `env -i` restored a removed archive with the
     identical SHA-256 and mode 0600; a second run restored nothing.
5. Not yet run: `sudo ./sync.sh --decrypt` (needs the sudo password), and a
   real SSH login after a reboot.

## 2026-12-07 — first `sudo ./sync.sh --decrypt` by the owner

1. 14:38:39: the owner ran `sudo ./sync.sh --decrypt`, and it printed
   nothing.
2. The journal shows the switch to the owner: `pam_unix(runuser:session)`
   opened a session for ctuk at 14:38:39, opened by uid 0, and closed it at
   14:38:42.
3. No error appeared, so the sealed passphrase was read. All three archives
   were present, so nothing was restored, and the file times stayed
   unchanged.
4. Change: `decrypt` and `encrypt` now end with a summary line, for example
   `restored 0; 3 already present in ~/.local/share/openwrt/backup`, so that
   silence is never the result.

## 2026-12-07: backup of 16:33

1. `openwrt.sh backup` wrote `openwrt-one-2026-12-07-163316.tar.gz` (6 435 bytes) to `~/.local/share/openwrt/backup` and its gpg copy (AES-256) to `openwrt/backup/`.
2. The encrypted copy is committed on the owner's instruction that backups go in as a commit.
