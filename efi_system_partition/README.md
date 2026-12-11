# EFI System Partition: space for the Dell BIOS update

fwupd refuses to stage the Dell BIOS update 1.40.0. The EFI System Partition
(ESP, `/dev/nvme0n1p1`, mounted at `/boot/efi`) has 52.0 MB free, and fwupd
requires 59.2 MB. Kernel images live on `/boot`, not on the ESP.
ARCH.md §4 states the cause.

Status (2026-12-11): the diagnosis and the inventory are done. ARCH.md §7
lists the removal options; the owner chooses one (PLAN.md unit 3). Nothing on
the ESP has changed.
