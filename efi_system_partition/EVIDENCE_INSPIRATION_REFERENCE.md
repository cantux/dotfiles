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

## Inspirations

- Reconciliation, as in bookkeeping: a total must equal the sum of its itemized entries. Here the total is the bytes in use that `statfs` reports; RPM's file database itemizes the first part, and the root listing must itemize the rest. A nonzero difference points at clusters that no directory entry references.
- Interval arithmetic (R. E. Moore, *Interval Analysis*, Prentice-Hall, 1966): each rounded number of the error message bounds an interval of exact values, and the two intervals together bound R and F. The LVFS payload size then replaced the intervals with exact values (ARCH §3).
