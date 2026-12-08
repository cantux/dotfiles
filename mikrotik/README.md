# mikrotik: MikroTik L009UiGS-2HaxD-IN

The L009 becomes a routed Wi-Fi repeater of the AT&T gateway and the wired LAN of the Raspberry Pis.

**Status, 2026-12-07:** the design is complete and the router is unchanged. Work continues at [PLAN.md](PLAN.md), unit 2 (Netinstall).

1. **Cables.** A Raspberry Pi occupies ether1, the Netinstall port. The laptop's USB adapter `enp115s0u2u1u3` reaches one of ether2–ether8 and takes ether1 during the install (ARCH F4, F7).
2. **No USB connection.** The router's USB port is a host port. Netinstall and all configuration run over the Ethernet cable (ARCH F9).
3. **Laptop side.** The management link and its checks are in [INSTR.md](INSTR.md) §1–2.

| File | Content |
|---|---|
| [ARCH.md](ARCH.md) | facts, decisions, topology, invariants, risks |
| [PLAN.md](PLAN.md) | ordered units with their checks |
| [INSTR.md](INSTR.md) | link, checks, Netinstall procedure |
| [MAP.md](MAP.md) | where every component lives |
| [WORKLOG.md](WORKLOG.md) | chronological record |
| [EVIDENCE_INSPIRATION_REFERENCE.md](EVIDENCE_INSPIRATION_REFERENCE.md) | sources |
