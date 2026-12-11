# ARCH

## 1. Terms

- **ESP**: the EFI System Partition, the FAT partition from which the firmware loads boot loaders and capsules. Here `/dev/nvme0n1p1`, mounted at `/boot/efi`.
- **Payload (P)**: the firmware image inside the LVFS cabinet. fwupd parses it and writes it to the ESP as a capsule file.
- **Free space (F)**: the free bytes of the ESP that `statfs` reports: free clusters × cluster size.
- **Required space (R)**: the free bytes that fwupd demands on the ESP before it stages a capsule.
- **Backup ROM**: a copy of the firmware that the firmware writes to the ESP during a capsule update. fwupd reserves space for one unless a quirk excludes it (E2).
- **Owner** of a file on the ESP: the software that creates the file: a CentOS package, Windows, the Dell firmware, or fwupd.

## 2. Facts (2026-12-11)

| # | Fact | Evidence |
|---|---|---|
| F1 | The ESP is a 150 MiB partition of type "EFI System", FAT32, with 2,048-byte clusters: 74,752 clusters (153,092,096 bytes), 49,368 in use (101,105,664 bytes), 25,384 free (51,986,432 bytes). The mount options `fmask=0077,dmask=0077` let only root read it. | `lsblk -o NAME,SIZE,FSTYPE,FSVER,PARTTYPENAME`; `stat -f /boot/efi`; `findmnt -b --target /boot/efi` |
| F2 | Windows (BitLocker volume `nvme0n1p3`, three recovery partitions) and CentOS share the disk and the ESP. The NVRAM boot entries name three files on the ESP: `\EFI\centos\shimx64.efi` (Boot0001, `centos`), `\EFI\Microsoft\Boot\bootmgfw.efi` (Boot0002, Windows Boot Manager), `\EFI\Boot\BootX64.efi` (Boot0000, created by the firmware). | `lsblk`; `efibootmgr` |
| F3 | Kernels and initramfs images live on `/boot`: `/dev/nvme0n1p7`, XFS, 1 GiB, 214 MiB free. | `ls -la /boot`; `kernel-install inspect` prints `Layout: other` and `Boot Root: /boot` (E6) |
| F4 | Three kernels are installed: 6.12.0-279, 6.12.0-284, 6.12.0-292. `/etc/dnf/dnf.conf` sets `installonly_limit=3`. | `rpm -q kernel` |
| F5 | RPM owns 13 paths on the ESP: 4 directories (`efi-filesystem`, `grub2-common`) and 9 files (`shim-x64`: 7, `grub2-efi-x64`: 2), together 9,283,484 bytes, 9,291,776 bytes in clusters. No package installs a kernel there. | `rpm -qa --qf '[%{FILENAMES}\n]'`; `rpm -q --qf '[%{FILESIZES}\t%{FILENAMES}\n]'` |
| F6 | The failed update: device "System Firmware" (Dell BIOS, plugin `uefi_capsule`), 1.39.0 → 1.40.0. Payload 29,094,978 bytes, cabinet 29,126,908 bytes. State: Failed. Error: `/boot/efi does not have sufficient space, required 59.2 MB, need additional 7.3 MB`. The history entry was created at 07:02:13 PST and last changed at 07:10:26 PST. GNOME Software cached the cabinet on 2026-10-28. | `fwupdmgr get-history`; LVFS metadata `/var/lib/fwupd/metadata/lvfs/firmware.xml.zst` (`size type="installed"`, `size type="download"`); `~/.cache/gnome-software/fwupd/*-firmware.cab` |
| F7 | The Secure Boot update did not fail: device "UEFI dbx", 20260402 → 20260707, state "Needs reboot". The system booted at 07:01:43 and has not rebooted since. | `fwupdmgr get-history`; `uptime -s` |
| F8 | fwupd 2.1.6 sets R to `RequireESPFreeSpace` when the configuration sets it; otherwise to P + 1 MiB for a device with the quirk flag `no-esp-backup`, and to 2P + 1 MiB for every other device. The second P is the space for the backup ROM. | E1, E2, E4 |
| F9 | fwupd prints sizes with `g_format_size()`: units of 1,000 bytes, rounded to the nearest tenth. | E3, E5 |
| F10 | fwupd 2.1.6 reads `RequireESPFreeSpace` as a count of bytes, although `fwupd.conf(5)` describes it in megabytes: a value of 32 sets R to 32 bytes. | E7 |
| F11 | The installed `/etc/fwupd/fwupd.conf` is the shipped default and does not set `RequireESPFreeSpace`: its size and mtime equal the RPM record, and the RPM digest equals the SHA-256 of upstream `data/fwupd.conf` (`[fwupd]` and one comment line). | `rpm -q --qf '[%{FILESIZES} %{FILEMTIMES:date} %{FILEDIGESTS}\n]' fwupd`; `stat`; E8 |
| F12 | No installed quirk carries `no-esp-backup`: `builtin.quirk.gz` holds 614 `Flags` lines and none names it. | `zcat /usr/share/fwupd/quirks.d/builtin.quirk.gz \| grep` |
| F13 | On `/boot`, `initramfs-6.12.0-214.el10.x86_64kdump.img` (42,660,864 bytes) belongs to a kernel that no longer exists: no package, no `/usr/lib/modules/6.12.0-214*`. | `rpm -q`; `ls` |

## 3. Arithmetic

1. F11 excludes a configured R, and F12 excludes `no-esp-backup`. By F8, R = 2P + 1,048,576.
2. With P = 29,094,978 (F6): R = 58,189,956 + 1,048,576 = 59,238,532 bytes, printed "59.2 MB" (F9).
3. With F = 51,986,432 (F1): R − F = 7,252,100 bytes, printed "7.3 MB".
4. Steps 2 and 3 reproduce both numbers of the error.
5. The check passes when F ≥ 59,238,532, that is, after removing at least 7,252,100 bytes of clusters. The removal list of PLAN unit 3 targets F ≥ 60,000,000, that is, at least 8,013,568 bytes (8.0 MB).

## 4. Cause

1. fwupd requires 59,238,532 bytes free on the ESP before it stages the BIOS capsule, and the ESP has 51,986,432 bytes free. fwupd refuses the update (§3).
2. The ESP is a 150 MiB partition that Windows, the Dell firmware and CentOS share (F1, F2). R equals 39 % of its 153,092,096 bytes.
3. No kernel image lives on the ESP (F3, F5). Removing a kernel frees space on `/boot` only, and dnf already keeps exactly its limit of three kernels (F4). The hypothesis of surplus kernel images on `/boot/efi` does not hold.
4. CentOS packages account for 9.3 MB of the 101.1 MB in use (F5). The remaining 91.8 MB belong to files that no package owns. Only a root listing can name them (PLAN unit 2).

## 5. Risks

- R1 Windows boot: removing a file under `\EFI\Microsoft`, or a file that an NVRAM entry names (F2), can make a system unbootable.
- R2 BitLocker: fwupd marks both updates `affects-fde` (`fwupdmgr get-devices`), and the Windows volume is BitLocker-encrypted (F2). The next reboot applies the dbx update (F7). Windows can then ask for the BitLocker recovery key.
- R3 The backup ROM (F8) can remain on the ESP after the BIOS update and leave F below R for the next update. Unit 6 measures F before and after.

## 6. Invariants for any removal

- I1 A raw image of `/dev/nvme0n1p1` exists, and WORKLOG.md records its SHA-256, before the first removal.
- I2 No removal touches a file that RPM owns (F5) or that an NVRAM entry names (F2).
- I3 WORKLOG.md lists every removed path with its size.
