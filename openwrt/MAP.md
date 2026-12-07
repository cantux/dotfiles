# MAP

Root of this work: `~/Projects/dotfiles`, branch `centos_xps_9700`. This
directory holds the router's management helper, its public host key and the
documentation. Two things stay outside git, in
`~/.local/share/openwrt/`:
- the configuration backups, in `backup/`;
- `openwrt_uplink-2026-12-07.tar.gz`, the archive of the first setup's project
  directory.

## Components

| Path (repo-relative) | Role |
|---|---|
| `openwrt/openwrt.sh` | Helper: `up`, `down`, `ssh`, `console`, `backup`, `encrypt`, `decrypt`. |
| `openwrt/backup/*.tar.gz.gpg` | Encrypted configuration backups (ARCH.md §3 item 5). |
| `openwrt/backup/.gitignore` | Admits only `*.gpg`, so plaintext archives cannot be committed. |
| `sync.sh --decrypt` | Calls `openwrt.sh decrypt`; under sudo it runs as the invoking user. |
| `openwrt/known_hosts` | The router's public ED25519 host key under the alias `openwrt-one`. |
| `openwrt/rollback.sh` | Router-side timer: restores the `/etc/config` snapshot and reboots unless disarmed. |
| `openwrt/README.md` | Entry point. |
| `openwrt/ARCH.md` | Topology, router interfaces, management design, console and bootloader. |
| `openwrt/INSTR.md` | Connect, console, recovery, backup, change under rollback, passphrase, host key. |
| `openwrt/WORKLOG.md` | Chronological record. |
| `openwrt/EVIDENCE_INSPIRATION_REFERENCE.md` | Sources. |
| `README.md`, section "Dell XPS 17 9700: OpenWrt One router" | Points here. |

## Live locations

| Location | Created by |
|---|---|
| NetworkManager profile `openwrt-mgmt`, `/etc/NetworkManager/system-connections/openwrt-mgmt.nmconnection`, autoconnect on | `openwrt.sh up`; removed by `openwrt.sh down` |
| `~/.local/state/openwrt/console.log` | `openwrt.sh console` |
| `~/.local/share/openwrt/backup/`: directory mode 0700, archives 0600; they hold secrets | `openwrt.sh backup`; `openwrt.sh decrypt` restores missing ones |
| GNOME login keyring entry "dotfiles: OpenWrt backup encryption", attributes `application dotfiles purpose openwrt-backup`; the copy for viewing | the owner, with the command of INSTR.md §4 item 1 |
| `~/.local/share/openwrt/backup-passphrase.cred`, mode 0600: the same passphrase, sealed with the TPM2; the scripts read it | `openwrt.sh seal` |
| `~/.local/share/openwrt/openwrt_uplink-2026-12-07.tar.gz`: the first setup's full log, evidence, console logs, change scripts and git history | archived 2026-12-07 from `~/Downloads/openwrt_uplink` |
| Router: `/etc/config/network`, `wireless`, `dhcp`, `firewall` | The router's configuration (ARCH.md §2) |
