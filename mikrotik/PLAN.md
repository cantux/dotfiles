# PLAN

## Goal

The owner's words (2026-12-07): "making microtik router L009 series specifically L009UiGs-2HaxD-IN working as a lan network that connects multiple raspberry pies and a repeater of the AT&T device".

Later the same day: "mikrotik will be similar to openwrt but with raspberrypis attached to it since it has more ports. one raspberry pi on port 1 is already attached."

## Units

The order is breadth first: install, access, uplink and LAN give a complete first form; the access point, hardening and backup follow.

| # | Unit | Check that shows it done | State |
|---|---|---|---|
| 1 | Design: device facts, the laptop's link, install path, topology | ARCH.md and EVIDENCE committed | done |
| 2 | Netinstall RouterOS 7.25.2 (`routeros`, `wifi-qcom`, arm) with the default configuration, over ether1; the laptop's cable takes ether1 from the Pi for the duration (INSTR §3) | after the cable moves to ether2, the laptop leases an address in 192.168.88.0/24 and the router answers at 192.168.88.1 | in progress: RouterOS 7.25.2 with the default configuration is installed (`netinstall-cli` reported success); the check waits for the laptop's cable in ether2 |
| 3 | Access and firmware: the owner logs in once with the sticker password and installs a laptop SSH key; helper `mikrotik.sh` (`up`, `ssh`); host key pinned; RouterBOOT upgraded | `mikrotik.sh ssh /system routerboard print` runs without a password prompt and shows `current-firmware` equal to `upgrade-firmware`; `/system resource print` shows 7.25.2 | open |
| 4 | Uplink: wifi1 as a station on the AT&T gateway's 2.4 GHz network, in the WAN list, with NAT (ARCH §2 item 2) | `/ping 1.1.1.1 count=3` on the router succeeds; the laptop's default route stays on `wlp0s20f3` | open: the owner types the Wi-Fi passphrase |
| 5 | LAN for the Raspberry Pis: ether1–ether8 in the bridge, reserved addresses, ether8's PoE-out mode read | the Pi on ether1 receives its reserved address and reaches the internet | open |
| 6 | Repeater access point: a virtual AP on wifi1 | a phone joins it and reaches the internet; the AP's behaviour while the uplink is down is recorded | open: wanted, as on the OpenWrt One (owner); the owner chooses the network name and types its passphrase |
| 7 | Hardening and backup: management services on the LAN only, a new admin password typed by the owner, an encrypted export in this repository | `/ip service print` lists only the kept services; the encrypted export decrypts and matches the router's export | open |

## Deferred

1. Reaching the Pis through the phase 2 VPN of `~/Projects/home_tunnel`: a route between 192.168.2.0/24 and 192.168.88.0/24.
2. IPv6 on the LAN.
3. A wired uplink to the gateway, if a cable run becomes possible: it removes the airtime risk of ARCH §5 item 1.
