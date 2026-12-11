# EFI System Partition: space for the Dell BIOS update

fwupd refuses to stage the Dell BIOS update 1.40.0. The EFI System Partition
(ESP, `/dev/nvme0n1p1`, mounted at `/boot/efi`) has 52.0 MB free, and fwupd
requires 59.2 MB. Kernel images live on `/boot`, not on the ESP.
ARCH.md §4 states the cause.

Status (2026-12-11): after a full image backup, the owner removed four unused
Windows boot fonts; the ESP now has 63.9 MB free. The BIOS update remains:
INSTR.md §5.
