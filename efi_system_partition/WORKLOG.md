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

## 2026-12-11 — ESP inventory and options

1. The owner ran the root listing of INSTR §2 at 07:31. Result: `logs/2026-12-11_esp_inventory.txt`.
2. Reconciliation: 210 entries, 101,105,664 bytes in clusters, equal to the bytes in use. `fsck.fat -n` finds no lost cluster chain; its dirty-bit warning reflects the mounted state (ARCH F14).
3. Composition: Dell firmware 65.0 MB (recovery files 62.4 MB), Windows 26.7 MB, CentOS 9.4 MB. The ESP holds no kernel image and no leftover capsule (ARCH F15–F17). Secure Boot is disabled (ARCH F19).
4. Sources: Dell KB 000132453 (recovery file; a BIOS update restores it), Microsoft KB 3086249 (font deletion), the fwupd wiki. support.microsoft.com serves automated clients a generic page, so the Microsoft text comes from its archived copy of 2018-01-11. No Dell document names `BIOS_PRE.rcv` or `BIOS_BIR.rcv`.
5. Options A, B and A + B with their effects (ARCH §7). Recommendation A: the four CJK boot fonts of Windows, 11,943,936 bytes.
6. INSTR §3–§5 hold the backup, removal and update commands. Nothing on the ESP was changed.

## 2026-12-11 — option A: backup and removal

1. Decision (owner): option A. At 08:02 the owner ran the single line that writes the image and runs `rm` only when the image reaches 157,286,400 bytes.
2. Backup (I1): `~/.local/share/efi_system_partition/2026-12-11_nvme0n1p1.img`, 157,286,400 bytes, SHA-256 `95ad6f03d7bb7096e95b9c37a42420bf393b3e4ad5cf68a4cfedac0966a830e0`. `fsck.fat -n` on the image reports 210 files and 49,368/74,752 clusters, the state of ARCH F14, and no error besides the dirty bit. `fsck.fat -n -l` lists the four fonts in the image under their FAT short names `CHS_BOOT.TTF`, `CHT_BOOT.TTF`, `JPN_BOOT.TTF`, `KOR_BOOT.TTF`.
3. Removed (I3), sizes in bytes:
   - `/boot/efi/EFI/Microsoft/Boot/Fonts/chs_boot.ttf` 3,696,816
   - `/boot/efi/EFI/Microsoft/Boot/Fonts/cht_boot.ttf` 3,879,400
   - `/boot/efi/EFI/Microsoft/Boot/Fonts/jpn_boot.ttf` 1,986,840
   - `/boot/efi/EFI/Microsoft/Boot/Fonts/kor_boot.ttf` 2,374,080
   Together 11,937,136 bytes, 11,943,936 bytes in clusters.
4. Check: 31,216 free clusters, F = 63,930,368 bytes, the value that ARCH §7 predicts for A; R = 59,238,532.
