# mikrotik: MikroTik L009UiGS-2HaxD-IN

The L009 takes the OpenWrt One's role: a Wi-Fi uplink to the AT&T gateway, NAT and its own Wi-Fi network. It also carries the Raspberry Pis on its eight ports.

**Status, 2026-12-07:** RouterOS 7.25.2 is installed with the default configuration. Next, the laptop's cable moves to ether2 and `./mikrotik.sh after` checks the router (unit 2); see [PLAN.md](PLAN.md).

1. **Cables.** ether1, the PoE-in port, is the Netinstall port and, until unit 5, the router's Internet port. The laptop uses ether2–ether8 (ARCH F4, F7).
2. **No USB connection.** The router's USB port is a host port. Netinstall and all configuration run over the Ethernet cable (ARCH F9).
3. **Helper.** `mikrotik.sh` fetches the files, manages the laptop's link and runs Netinstall ([INSTR.md](INSTR.md) §1, §3).

| File | Content |
|---|---|
| [ARCH.md](ARCH.md) | facts, decisions, topology, invariants, risks |
| [PLAN.md](PLAN.md) | ordered units with their checks |
| [INSTR.md](INSTR.md) | link, checks, Netinstall procedure |
| [MAP.md](MAP.md) | where every component lives |
| [WORKLOG.md](WORKLOG.md) | chronological record |
| [EVIDENCE_INSPIRATION_REFERENCE.md](EVIDENCE_INSPIRATION_REFERENCE.md) | sources |
