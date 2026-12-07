# WORKLOG

## 2026-12-06 — First setup

The full record, with configuration backups and generated secrets, is in
`~/Downloads/openwrt_uplink/` (its WORKLOG.md; not in git). Summary:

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
