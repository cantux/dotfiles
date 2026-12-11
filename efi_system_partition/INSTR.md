# INSTR

## 1. Read-only checks without root

1. ESP free space: `stat -f -c 'cluster=%S total=%b free=%f' /boot/efi`. Free bytes = cluster × free.
2. fwupd results per device: `fwupdmgr get-history` (fields `Update State`, `Update Error`).
3. The pending BIOS release and its payload size:
   `fwupdmgr get-updates --json --no-unreported-check --no-metadata-check | jq -c '.Devices[] | {Name, Version, Releases: [.Releases[] | {Version, Size}]}'`
4. Location of the kernels: `kernel-install inspect | grep -E 'Layout|Boot Root'`; `ls /boot`.
5. RPM-owned paths on the ESP: `rpm -qa --qf '[%{FILENAMES}\n]' | grep '^/boot/efi'`.

## 2. ESP inventory (root, read-only)

1. From the repository root, the owner runs:

   ```
   sudo sh -c 'find /boot/efi -xdev -printf "%y\t%s\t%TY-%Tm-%Td\t%p\n"; echo "== fsck.fat -n -v"; fsck.fat -n -v /dev/nvme0n1p1 2>&1' > efi_system_partition/logs/2026-12-11_esp_inventory.txt
   ```

   Each `find` line holds four tab-separated fields: type (`d` directory, `f` file), size in bytes, modification date, path. `fsck.fat -n` checks the file system and writes nothing.

2. Reconciliation: the clusters of all listed entries sum to the bytes in use (ARCH F1), unless the FAT holds chains that no directory entry references; `fsck.fat` reports such chains.

   ```
   awk -F'\t' 'NF == 4 {s += int(($2 + 2047) / 2048) * 2048} END {print s}' efi_system_partition/logs/2026-12-11_esp_inventory.txt
   ```

3. Bytes per top-level directory:

   ```
   awk -F'\t' 'NF == 4 {n = split($4, p, "/"); k = p[4]; if (k == "EFI" && n >= 5) k = k "/" p[5]; s[k] += int(($2 + 2047) / 2048) * 2048} END {for (k in s) print s[k] "\t/boot/efi/" k}' efi_system_partition/logs/2026-12-11_esp_inventory.txt | sort -n
   ```
