# WORKLOG

## 2026-12-11 — diagnosis without root

1. Request (owner): fwupd reported `/boot/efi does not have sufficient space, required 59.2 MB, need additional 7.3 MB`. The owner's hypothesis: surplus kernel images on `/boot/efi`. The owner asked for the cause first.
2. Kernels: they live on `/boot` (`nvme0n1p7`, XFS), not on the ESP; three are installed, which equals `installonly_limit=3`. The hypothesis does not hold (ARCH F3–F5).
3. Failed update: the Dell BIOS 1.39.0 → 1.40.0 (`uefi_capsule`, payload 29,094,978 bytes). The dbx update did not fail; it waits for the next boot (ARCH F6, F7).
4. Rule: fwupd 2.1.6 requires 2P + 1 MiB free, read in the source at tag 2.1.6. The configuration and the quirks leave this default in force. With P = 29,094,978 and F = 51,986,432 the rule reproduces both numbers of the error exactly (ARCH §3).
5. Side finding: fwupd reads `RequireESPFreeSpace` in bytes, whereas its manual states megabytes (ARCH F10).
6. Accounting: RPM owns 9.3 MB of the 101.1 MB in use. The ESP is mounted `fmask=0077,dmask=0077` and `sudo` asks for a password, so the listing of the other 91.8 MB waits for the owner (PLAN unit 2).
7. Side finding on `/boot`: an orphaned kdump initramfs of the removed kernel 6.12.0-214, 42,660,864 bytes (ARCH F13). Not removed.
8. Nothing on the ESP or `/boot` was changed.
