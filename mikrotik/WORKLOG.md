# WORKLOG

## 2026-12-07: unit 1, design

1. **Request (owner).**
   - The L009UiGS-2HaxD-IN becomes a LAN for several Raspberry Pis and a repeater of the AT&T gateway.
   - The owner asked whether to add a USB connection to install a new image.
2. **The laptop's link.**
   - `enp115s0u2u1u3`, an RTL8153 USB adapter, had carrier at 1 Gb/s and no NetworkManager profile.
   - I added the in-memory profile `mikrotik-mgmt` (INSTR §1). The default route stayed on `wlp0s20f3`.
   - This laptop change preceded PLAN.md; it carries no router change.
3. **Observations (ARCH F7).**
   - One neighbour with a Routerboard.com hardware address answers ICMPv6 echo at its link-local address. It ignores echo sent to the all-nodes multicast address.
   - No DHCPv4 offer arrived within 20 s.
   - No LLDP frame arrived within several minutes.
4. **Sources read.** The product page, the user manual, the Netinstall, upgrading and WiFi pages, MikroTik's newest-version files and the download sizes (ARCH F1–F6, F8, F9).
5. **Answer to the USB question.**
   - No USB connection exists for this purpose, because the router's USB port is a host port (F9).
   - Netinstall runs over the Ethernet cable on ether1 (F4).
6. **Decisions.** ARCH §2.
7. **The router is unchanged.**

## 2026-12-07: owner direction; F7 corrected

1. **Direction (owner).** The L009 takes the OpenWrt One's role and adds the Raspberry Pis on its ports. Unit 6, its own Wi-Fi network, is therefore wanted (ARCH §2 item 4).
2. **Topology (owner).** A Raspberry Pi is attached to ether1.
3. **Correction of F7.**
   - With the Pi on ether1, the laptop sits on one of ether2–ether8.
   - A second DHCP attempt, after re-activating `mikrotik-mgmt`, also brought no lease, and no LLDP frame arrived in over 30 minutes.
   - The default configuration would offer a lease on those ports, so the router runs another configuration. This adds weight to decision 1.
   - Netinstall now also needs the Pi to make way for the laptop on ether1 (INSTR §3 items 4 and 6).
4. **Side question (owner).** Whether every Raspberry Pi needs a microSD card to run Debian: no (ARCH F10, from the official documentation sources, E11).

## 2026-12-07: unit 2 prepared

1. **Request (owner).** The owner connected the laptop's cable to "port 1" and asked for the binaries and the scripts of the next stage, in parallel with the Raspberry Pi work.
2. **Files** (`./mikrotik.sh fetch`, into `~/.local/share/mikrotik/7.25.2/`), with their SHA-256:
   - `netinstall-7.25.2.tar.gz`: `45ed785ab5e8bd5b6a8a41ee56452c5ecb8e909d3a56e4a93a3bcc2c96e87f76`
   - `routeros-7.25.2-arm.npk`: `4005d650b84916cfee8060974737fb1077d481de4af1a0d4549d0e5549af168f`
   - `wifi-qcom-7.25.2-arm.npk`: `32db3adcf001c8de6a0fbd8f62cb0d6a5ef50d8d3a9e60188c7a9446c5a955cf`
   - `netinstall/netinstall-cli`, unpacked: `489b263be01751d38ae11e019c6a4d4fb10395d92aba2b20863c88f8a7c48073`
   - MikroTik's published checksums were not located; the files came over HTTPS from `download.mikrotik.com`.
3. **Netinstall runs here (F11).** The archive holds `LICENSE.txt` and a static 32-bit x86 `netinstall-cli`, and this kernel executes 32-bit programs.
4. **Helper `mikrotik.sh`.**
   - Subcommands: `fetch`, `up`, `netinstall`, `after`, `status`.
   - The profile now reconnects by itself, so it survives the router's restarts during Netinstall.
   - `fetch` and `status` ran; `netinstall` and `after` wait for the owner.
5. **Observations on "port 1" (F7).**
   - The router leased 192.168.88.253/24 from 192.168.88.1 and serves a page titled "RouterOS".
   - No LLDP frame arrived within 120 s.
   - The earlier conclusion that the configuration is non-default is withdrawn: either the first port was ether1, or the configuration differs from the default. Netinstall answers only through ether1 and settles it.

## 2026-12-07: unit 2, installation

1. **Netinstall (owner).**
   - The owner ran `./mikrotik.sh netinstall` with the laptop's cable in the PoE-in port.
   - `netinstall-cli` 7.25.2 found the router, formatted it, sent the packages, applied the default configuration and reported "Successfully finished installing".
   - That port is therefore ether1, which resolves F7.
2. **No lease afterwards.** `./mikrotik.sh after` found no lease within 25 s, because the cable was still in ether1, now the Internet port. The router answers ICMPv6 at its link-local address.
3. **Changes to `mikrotik.sh`.**
   - The link requests DHCP without a time limit, so moving the cable is enough.
   - `after` waits up to 90 s and names the cause when no lease comes.
4. **Open.** The check of unit 2 runs once the cable is in ether2.
