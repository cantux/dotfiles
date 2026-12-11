# Evidence, inspirations, references

## Primary sources

Read on 2026-12-11. Line numbers refer to fwupd tag 2.1.6, the installed version (`fwupd-2.1.6-1.el10`).

- E1 fwupd, `plugins/uefi-capsule/fu-uefi-capsule-device.c`: line 39 defines `FU_UEFI_CAPSULE_EXTRA_SIZE_REQUIRED` as `FU_MB`; lines 800–837 (`fu_uefi_capsule_device_prepare_firmware`) compute R and call the check. `libfwupdplugin/fu-common.h` line 79 defines `FU_MB` as 2^20. https://github.com/fwupd/fwupd/blob/2.1.6/plugins/uefi-capsule/fu-uefi-capsule-device.c
- E2 fwupd, `plugins/uefi-capsule/README.md`, lines 191–196: "`Flags=no-esp-backup`: The UEFI ESRT entry does not need extra ESP space to write a backup ROM." https://github.com/fwupd/fwupd/blob/2.1.6/plugins/uefi-capsule/README.md
- E3 fwupd, `libfwupdplugin/fu-volume.c`, `fu_volume_check_free_space` from line 668; line 700 holds the error text. The installed `/usr/lib64/fwupd-2.1.6/libfwupdplugin.so` contains the same text. https://github.com/fwupd/fwupd/blob/2.1.6/libfwupdplugin/fu-volume.c
- E4 `fwupd.conf(5)`, installed manual, `RequireESPFreeSpace`: "By default this is dynamically set to at least twice the size of the payload."
- E5 GLib, `g_format_size()`: sizes are "displayed rounded to the nearest tenth"; "The prefix units base is 1000". https://docs.gtk.org/glib/func.format_size.html
- E6 `kernel-install(8)`, installed manual (systemd): section "THE $BOOT PARTITION"; layout `other`: "Some other layout not understood natively by kernel-install."
- E7 fwupd, `plugins/uefi-capsule/fu-uefi-capsule-plugin.c`, lines 603–619 (`fu_uefi_capsule_plugin_load_config`): `fu_strtoull` parses `RequireESPFreeSpace`, and the value reaches the device unscaled. https://github.com/fwupd/fwupd/blob/2.1.6/plugins/uefi-capsule/fu-uefi-capsule-plugin.c
- E8 fwupd, `data/fwupd.conf`, SHA-256 `a25bd457c86be85a286cd175d94e30fa152eb119c95b2a7db8a495886cdd7654`. https://github.com/fwupd/fwupd/blob/2.1.6/data/fwupd.conf

- E9 fwupd wiki, "LVFS Triaged Issue: ESP too small": solutions "Delete log files or debug dumps from the ESP" and "Reinstall your system and allocate at least 500MiB for the ESP partition". https://github.com/fwupd/fwupd/wiki/LVFS-Triaged-Issue:-ESP-too-small
- E10 Dell, "How to Recover BIOS on a Dell Computer After Boot or POST Failure", KB 000132453, version 34, last modified 2026-10-07: "On UEFI systems, the recovery file is in the EFI System Partition (ESP) at: \EFI\Dell\BIOS\"; "The BIOS update automatically restores the recovery file to your hard drive". https://www.dell.com/support/kbdoc/en-us/000132453/
- E11 Microsoft, "We couldn't update system reserved partition" error installing Windows 10, KB 3086249, archived copy of 2018-01-11: "navigate to the Fonts folder by typing cd EFI\Microsoft\Boot\Fonts. Once there, type del *.* to delete font files."; "Optional: Remove unused font files at Y:\EFI\Microsoft\Boot\Fonts." https://web.archive.org/web/20180111042334/https://support.microsoft.com/en-us/help/3086249/-we-couldn-t-update-system-reserved-partition-error-installing-windows. The live page serves automated clients a generic page; its current text is unverified.
- E12 Dell Community, "Dell files in EFI partition", a user forum and not a Dell statement: the recovery subdirectory "contains the BIOS recovery files (.rcv files)" of the current and the previous BIOS. https://www.dell.com/community/en/conversations/xps-desktops/dell-files-in-efi-partition/647f9c8cf4ccf8a8de0afac5
- E13 Linux 6.12, `fs/fat/inode.c` line 666, `fat_set_state()`: sets `FAT_STATE_DIRTY` (0x01, `include/uapi/linux/msdos_fs.h` line 88) in the FAT32 boot sector's `state` field (line 152, offset 65) while the volume is mounted. https://github.com/torvalds/linux/blob/v6.12/fs/fat/inode.c
- Gap: no source states the purpose of `BIOS_BIR.rcv`. A Badcaps forum thread that search results associate with it returned HTTP 403 and remained unread.

## Inspirations

- Reconciliation, as in bookkeeping: a total must equal the sum of its itemized entries. Here the total is the bytes in use that `statfs` reports; RPM's file database itemizes the first part, and the root listing must itemize the rest. A nonzero difference points at clusters that no directory entry references.
- Interval arithmetic (R. E. Moore, *Interval Analysis*, Prentice-Hall, 1966): each rounded number of the error message bounds an interval of exact values, and the two intervals together bound R and F. The LVFS payload size then replaced the intervals with exact values (ARCH §3).
