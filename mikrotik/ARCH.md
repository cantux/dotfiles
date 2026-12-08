# ARCH

## 1. Facts

| # | Fact | Evidence |
|---|---|---|
| F1 | The L009UiGS-2HaxD-IN has a dual-core 800 MHz IPQ-5018 running ARM 32-bit code, 512 MB RAM and 128 MB NAND. Its ports are eight 1 Gb/s Ethernet ports, one 2.5 Gb/s SFP port, one USB 3.0 Type-A port and one RJ45 serial console port. ether1 accepts 802.3af/at PoE; ether8 supplies passive PoE. Its only radio is 2.4 GHz 802.11b/g/n/ax with two chains. It runs RouterOS v7 at licence level 5, and its default packages include `wifi-qcom`. | E1, E2 |
| F2 | The newest RouterOS versions are 7.25.2 (stable) and 7.24.7 (long-term). | E6 |
| F3 | The default configuration makes ether1 the Internet port, blocks access from it, and serves the LAN at 192.168.88.1. The login is `admin` with the password on the sticker; some models have none. | E2 |
| F4 | Netinstall reformats the storage and erases the configuration and user files; it keeps the licence key and the RouterBOOT settings. It runs over ether1, or a port marked BOOT, with a direct cable. The Linux tool `netinstall-cli` runs as root; `-r` applies the default configuration, `-e` leaves the configuration empty. | E3 |
| F5 | The device enters Etherboot when Reset is pressed 1–2 s after power-on and held until Netinstall lists it. A logged-in user can instead set `boot-device=try-ethernet-once-then-nand` and reboot. | E2, E3 |
| F6 | An installed RouterOS upgrades in place, from MikroTik's servers or from uploaded `.npk` files, followed by a reboot; `/system routerboard upgrade` and a second reboot then upgrade RouterBOOT. An old version cannot always reach the newest in one step. | E4 |
| F7 | The laptop reaches the router through the USB adapter `enp115s0u2u1u3` (RTL8153, 1 Gb/s, full duplex). The router's hardware address belongs to Routerboard.com.<br>On the first port, it offered no DHCPv4 lease in two attempts. After the owner moved the cable to "port 1", it leased 192.168.88.253/24, with server, gateway and DNS at 192.168.88.1 and a 30-minute lease; its web page is titled "RouterOS".<br>No LLDP frame arrived on either port.<br>The default configuration (F3) serves DHCP on ether2–ether8, not on ether1. Netinstall then reached the router through the port marked PoE-in, which is therefore ether1 (F4); that port offered no lease before or after the reinstall. The port that leased 192.168.88.253 is another port, and the router's earlier behaviour matches the default configuration. | E8, E9 |
| F8 | 802.11ax radios use the `wifi` driver of the `wifi-qcom` package. Its modes include ap, station, station-bridge and station-pseudobridge. station-bridge works only with the `wifi` driver at both ends; station-pseudobridge translates MAC addresses. A radio carries further virtual interfaces bound to a master interface. The documentation states nothing about a virtual AP on a radio whose master interface is a station. | E5 |
| F9 | The USB port is a Standard-A receptacle, the host-side connector, and the product page names an LTE modem and container storage as its uses. A computer cannot attach to it as a USB device. | E1, E10 |
| F10 | A Raspberry Pi boots without a microSD card as follows. The 3B+ and Zero 2 W boot from USB storage out of the box; the 2B v1.2, 3B and 3A+ do so after a permanent one-time OTP setting. The 4, 5 and later boot from USB or the network as the EEPROM bootloader's `BOOT_ORDER` selects, and the 5 also from NVMe. The 1, the 2 before v1.2 and the Zero need a card, at least one holding only `bootcode.bin`. Network boot uses the built-in wired port only, and the Zero 2 W and 3A+ cannot do it. Raspberry Pi OS is based on Debian. | E11 |
| F11 | `netinstall-cli` 7.25.2 is a statically linked 32-bit x86 program. This laptop's kernel runs 32-bit programs (`CONFIG_IA32_EMULATION=y`, not disabled by default or on the command line). | E12 |

## 2. Decisions

1. **Install path: Netinstall (unit 2).** The device's history and installed version were unknown. Netinstall reaches 7.25.2 in one step and removes any unknown configuration (F4, F6); the licence stays (F4). Its costs are root on the laptop, three downloads and the Reset button. No USB connection takes part (F9).
2. **Uplink: routed station.** wifi1 joins the AT&T gateway's 2.4 GHz network as a station in the WAN list, with NAT to the LAN. station-bridge is excluded because the gateway is not a MikroTik device (F8). The OpenWrt One's uplink follows the same pattern (`../openwrt/ARCH.md`).
3. **Addresses.** The LAN keeps the default 192.168.88.0/24, which overlaps neither the gateway's 192.168.1.0/24 nor the OpenWrt One's 192.168.2.0/24.
4. **The OpenWrt One as the model (owner).** The L009 takes the OpenWrt One's role: Wi-Fi uplink to the gateway, NAT, and its own Wi-Fi network (unit 6). It adds the Raspberry Pis on its eight ports.
5. **Management link on the laptop.** The NetworkManager profile `mikrotik-mgmt` accepts no default route, no routes and no DNS servers from the router and uses route metric 1000. Wi-Fi therefore keeps the default route and wins any overlapping prefix.

## 3. Topology (target)

```
AT&T gateway 192.168.1.254
        │ 2.4 GHz Wi-Fi
        ▼
wifi1: station, WAN list, DHCP client, NAT
L009UiGS-2HaxD-IN: bridge 192.168.88.1/24, DHCP server
 ├── ether1: Raspberry Pi (attached), reserved address
 ├── ether2–ether8: further Raspberry Pis, and the laptop enp115s0u2u1u3 (management)
 └── virtual AP on wifi1: the L009's own Wi-Fi network (unit 6)
```

## 4. Invariants

1. The laptop's Wi-Fi keeps the default route and DNS.
2. This repository is public: no password, passphrase, SSID, MAC address or serial number enters it, and configuration backups enter it only gpg-encrypted, as in `../openwrt/`.
3. The router accepts management only from its LAN side.
4. Only the owner types a password: the sticker password, the new admin password, the Wi-Fi passphrase.

## 5. Risks

1. **Airtime.** The uplink, the AP of unit 6 and the OpenWrt One's uplink share the gateway's 2.4 GHz channel.
2. **Station and AP on one radio.** The documentation is silent (F8); unit 6 tests the behaviour.
3. **The laptop's firewall during Netinstall.** firewalld's `public` zone admits no BOOTP or TFTP; unit 2 places `mikrotik-mgmt` in the `trusted` zone for its duration.
4. **Passive PoE on ether8 (F1).** Unit 5 reads the port's PoE-out mode before a Pi uses that port.
