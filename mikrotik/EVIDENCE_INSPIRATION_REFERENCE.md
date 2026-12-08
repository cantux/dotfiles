# EVIDENCE, INSPIRATION, REFERENCE

## 1. Evidence

help.mikrotik.com states that it is frozen and names https://manual.mikrotik.com/docs/introduction/ as the current documentation (E3, E5).

| # | Source | Supports | Status |
|---|---|---|---|
| E1 | Product page, https://mikrotik.com/product/l009uigs_2haxd_in: specifications, the USB uses named in the text, the default package list for 7.25.2 | F1, F9 | read 2026-12-07 |
| E2 | User manual, https://manual.mikrotik.com/hardware/l009uigs-2haxd-in/: port list, reset button, Etherboot, default login, ether1 as the Internet port | F1, F3, F5 | read 2026-12-07 |
| E3 | Netinstall, https://help.mikrotik.com/docs/spaces/ROS/pages/24805390/Netinstall: what it erases and keeps, the port, Etherboot, `netinstall-cli` options and example | F4, F5 | read 2026-12-07 |
| E4 | Upgrading and installation, https://help.mikrotik.com/docs/spaces/ROS/pages/328142/Upgrading+and+installation: in-place upgrade, RouterBOOT upgrade, release channels | F6 | read 2026-12-07 |
| E5 | WiFi, https://help.mikrotik.com/docs/spaces/ROS/pages/224559120/WiFi (last updated 2026-04-16): driver packages, interface modes, station-bridge restriction, master interfaces | F8 | read 2026-12-07 |
| E6 | https://upgrade.mikrotik.com/routeros/NEWESTa7.stable and `NEWESTa7.long-term` | F2 | read 2026-12-07 |
| E7 | HTTP HEAD of the three files under https://download.mikrotik.com/routeros/7.25.2/ | INSTR §3 item 1 | read 2026-12-07 |
| E8 | The laptop: `ethtool`, `udevadm info`, `nmcli` (device, DHCP4, LLDP), `ip -6 neigh`, `ping -6` | F7 | observed 2026-12-07 |
| E9 | The IEEE OUI registry as shipped in `/usr/share/hwdata/oui.txt` and in the systemd hwdb (`systemd-hwdb query`) | F7 | read 2026-12-07 |
| E10 | Universal Serial Bus 3.2 Specification, USB Implementers Forum: the Standard-A receptacle belongs to hosts and to hub downstream ports | F9 | not re-fetched |
| E11 | Raspberry Pi documentation sources, https://github.com/raspberrypi/documentation/tree/master/documentation/asciidoc/computers (rendered at https://www.raspberrypi.com/documentation/computers/raspberry-pi.html): `raspberry-pi/boot-msd.adoc`, `boot-usb.adoc`, `bootmodes.adoc`, `boot-net.adoc`, `boot-nvme.adoc`, `os/rpi-os-introduction.adoc` | F10 | read 2026-12-07 |
| E12 | The laptop: `file` and `tar -tzvf` on the Netinstall archive; `/boot/config-$(uname -r)`; `/proc/cmdline` | F11 | observed 2026-12-07 |

## 2. Inspiration

1. **The OpenWrt One** in this repository (`../openwrt/ARCH.md`): a routed repeater of the same gateway, with a station uplink and NAT. The L009 repeats that pattern.
2. **RFC 1918,** Address Allocation for Private Internets, https://www.rfc-editor.org/rfc/rfc1918 (not re-fetched): the three LANs take distinct /24 prefixes from 192.168.0.0/16.
