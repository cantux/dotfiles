# MAP

## 1. Files

| File | Role |
|---|---|
| README.md | entry point and status |
| mikrotik.sh | helper: `fetch`, `up`, `netinstall`, `after`, `status` |
| ARCH.md | facts F1–F11, decisions, topology, invariants, risks |
| PLAN.md | goal, units 1–7, checks, states |
| INSTR.md | management link, read-only checks, Netinstall procedure |
| WORKLOG.md | chronological record |
| EVIDENCE_INSPIRATION_REFERENCE.md | sources E1–E12 and inspirations |

## 2. Components and where they live

| Component | Location | Role in the whole |
|---|---|---|
| Router | MikroTik L009UiGS-2HaxD-IN; its configuration lives on the device | uplink to the gateway; LAN for the Raspberry Pis |
| Raspberry Pis | ether1 (one attached); later further ports | the LAN's hosts |
| Management link | NetworkManager profile `mikrotik-mgmt` on `enp115s0u2u1u3`, in memory | the laptop's path to the router |
| Installation files | `~/.local/share/mikrotik/<version>/`, outside git | Netinstall input |
| Upstream | AT&T gateway 192.168.1.254 and its 2.4 GHz network | internet access |
| Related topic | `../openwrt/` | the OpenWrt One, a routed repeater of the same gateway |
