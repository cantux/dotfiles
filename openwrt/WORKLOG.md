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
