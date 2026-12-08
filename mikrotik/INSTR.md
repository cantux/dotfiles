# INSTR

## 1. Management link on the laptop

1. `./mikrotik.sh up` creates the NetworkManager profile `mikrotik-mgmt` on `enp115s0u2u1u3`, in memory only:
   - DHCP without a time limit, with no default route, no DNS and route metric 1000;
   - automatic reconnection after a cable or router restart.

   A reboot removes the profile.
2. `./mikrotik.sh status` shows the link, its address, its neighbours and the route to the internet. That route must stay on `wlp0s20f3`.

## 2. Read-only checks (ARCH F2, F7)

1. Link: `ethtool enp115s0u2u1u3` reports 1000 Mb/s, full duplex, link detected.
2. Neighbour: `ip -6 neigh show dev enp115s0u2u1u3` lists the router. `systemd-hwdb query OUI:XXXXXX`, with the first six hex digits of its hardware address, prints `Routerboard.com`.
3. Lease: `nmcli -f IP4.ADDRESS,DHCP4 device show enp115s0u2u1u3`.
4. LLDP: `nmcli device lldp list ifname enp115s0u2u1u3`.
5. Newest RouterOS: `curl -s https://upgrade.mikrotik.com/routeros/NEWESTa7.stable` prints the version and a Unix time.

## 3. Netinstall (unit 2)

1. `./mikrotik.sh fetch` downloads the files below into `~/.local/share/mikrotik/7.25.2/`, outside git. It unpacks `netinstall-cli` and prints the SHA-256 values recorded in WORKLOG.md.

   | File | Bytes |
   |---|---|
   | `netinstall-7.25.2.tar.gz` | 46 454 825 |
   | `routeros-7.25.2-arm.npk` | 12 267 613 |
   | `wifi-qcom-7.25.2-arm.npk` | 10 543 249 |

2. The laptop's cable goes into ether1, the PoE-in port. The Raspberry Pi stays unplugged for the duration.
3. The owner runs `./mikrotik.sh netinstall` in a terminal.
   - It gives the link 192.168.88.2/24 in firewalld's `trusted` zone.
   - It then runs the following command through `sudo`:

   ```
   netinstall-cli -r -i enp115s0u2u1u3 -a 192.168.88.3 routeros-7.25.2-arm.npk wifi-qcom-7.25.2-arm.npk
   ```

4. The owner powers the router off and on, presses Reset 1–2 s after power-on, and holds it until `netinstall-cli` reports the router. If it never does, the cable is not in ether1 (ARCH F4).
5. After the installation and reboot:
   - the laptop's cable moves to ether2;
   - the Pi returns to ether1, which the default configuration keeps as the Internet port until unit 5.
6. `./mikrotik.sh after` returns the link to DHCP and the default zone. The check is a lease in 192.168.88.0/24 and replies from 192.168.88.1. It waits up to 90 s, since the router needs time to boot. Without a lease, it reports that the cable is still in ether1.
