# INSTR

## 1. Management link on the laptop

The profile lives in memory only: a reboot or `nmcli connection delete mikrotik-mgmt` removes it.

```
nmcli connection add type ethernet con-name mikrotik-mgmt ifname enp115s0u2u1u3 save no \
  connection.autoconnect no connection.lldp enable-rx \
  ipv4.method auto ipv4.may-fail yes ipv4.dhcp-timeout 20 \
  ipv4.never-default yes ipv4.ignore-auto-dns yes ipv4.ignore-auto-routes yes ipv4.route-metric 1000 \
  ipv6.method link-local ipv6.route-metric 1000
nmcli --wait 45 connection up mikrotik-mgmt
ip route get 1.1.1.1
```

The last command must name `wlp0s20f3`.

## 2. Read-only checks (ARCH F2, F7)

1. Link: `ethtool enp115s0u2u1u3` reports 1000 Mb/s, full duplex, link detected.
2. Neighbour: `ip -6 neigh show dev enp115s0u2u1u3` lists the router; `systemd-hwdb query OUI:XXXXXX`, with the first six hex digits of its hardware address, prints `Routerboard.com`.
3. Reply: `ping -6 -c 2 <link-local address>%enp115s0u2u1u3`.
4. Lease: `nmcli -f IP4.ADDRESS,DHCP4 device show enp115s0u2u1u3` is empty on ether1 under the default configuration.
5. LLDP: `nmcli device lldp list ifname enp115s0u2u1u3`.
6. Newest RouterOS: `curl -s https://upgrade.mikrotik.com/routeros/NEWESTa7.stable` prints the version and a Unix time.

## 3. Netinstall (unit 2; waits for the owner's go-ahead)

1. Download from `https://download.mikrotik.com/routeros/7.25.2/` into the new directory `~/.local/share/mikrotik/7.25.2/`, outside git, and record each file's SHA-256 in WORKLOG.md:

   | File | Bytes |
   |---|---|
   | `netinstall-7.25.2.tar.gz` | 46 454 825 |
   | `routeros-7.25.2-arm.npk` | 12 267 613 |
   | `wifi-qcom-7.25.2-arm.npk` | 10 543 249 |

2. Unpack the archive into its own new directory.
3. Give the laptop a fixed address and the `trusted` zone for the duration:
   ```
   nmcli connection modify --temporary mikrotik-mgmt ipv4.method manual ipv4.addresses 192.168.88.2/24 connection.zone trusted
   nmcli connection up mikrotik-mgmt
   ```
4. The owner unplugs the Raspberry Pi from ether1, moves the laptop's cable into ether1, and starts the installer:
   ```
   sudo ./netinstall-cli -r -i enp115s0u2u1u3 -a 192.168.88.3 routeros-7.25.2-arm.npk wifi-qcom-7.25.2-arm.npk
   ```
5. The owner powers the router off, powers it on, presses Reset after 1–2 s and holds it until `netinstall-cli` reports the device.
6. After the installation and reboot, the owner moves the laptop's cable to ether2 and returns the Pi to ether1. The default configuration keeps ether1 as the Internet port until unit 5. The laptop returns to DHCP:
   ```
   nmcli connection modify --temporary mikrotik-mgmt ipv4.method auto ipv4.addresses '' connection.zone ''
   nmcli connection up mikrotik-mgmt
   ```
7. Check: `ip -4 -brief address show dev enp115s0u2u1u3` shows an address in 192.168.88.0/24; `ping -c 2 192.168.88.1` succeeds.
