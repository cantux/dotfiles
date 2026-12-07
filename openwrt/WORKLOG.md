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
