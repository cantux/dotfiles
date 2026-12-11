# MAP

## 1. Files

| File | Role |
|---|---|
| README.md | entry point and status |
| ARCH.md | terms, facts F1–F13, arithmetic, cause, risks, invariants |
| PLAN.md | goal, units 1–6, checks, states |
| INSTR.md | read-only checks; the root inventory |
| WORKLOG.md | chronological record |
| EVIDENCE_INSPIRATION_REFERENCE.md | sources E1–E8, inspirations |
| logs/ | listings of the ESP made as root |

## 2. Components and where they live

| Component | Location | Role in the whole |
|---|---|---|
| ESP | `/dev/nvme0n1p1`, FAT32, `/boot/efi` | boot loaders of CentOS (shim, GRUB) and Windows; capsules that fwupd stages for the firmware |
| `/boot` | `/dev/nvme0n1p7`, XFS | kernels, initramfs images, GRUB configuration |
| fwupd 2.1.6 | system daemon, plugin `uefi_capsule` | fetches the BIOS cabinet, compares R with F, writes the capsule to the ESP |
| Dell firmware, BIOS 1.39.0 | SPI flash | applies the capsule at the next boot; writes a backup ROM to the ESP (fwupd's assumption, ARCH F8) |
