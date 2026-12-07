# MAP

Root of this work: `~/Projects/dotfiles`, branch `centos_xps_9700`. This
directory holds the router's management helper, its public host key and the
documentation. The full record of the first setup, with configuration backups
and generated secrets, stays outside git in `~/Downloads/openwrt_uplink/`.

## Components

| Path (repo-relative) | Role |
|---|---|
| `openwrt/openwrt.sh` | Helper: `up`, `down`, `ssh`, `console`, `backup`. |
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
| Router: `/etc/config/network`, `wireless`, `dhcp`, `firewall` | The router's configuration (ARCH.md §2) |
