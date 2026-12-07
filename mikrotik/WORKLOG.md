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
