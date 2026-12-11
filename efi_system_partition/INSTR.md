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

## 3. Backup image of the ESP (PLAN unit 4)

1. `mkdir -p ~/.local/share/efi_system_partition`
2. The owner runs the following line. The owner's shell writes the file, so the owner owns it.

   ```
   sudo dd if=/dev/nvme0n1p1 bs=1M status=none > ~/.local/share/efi_system_partition/2026-12-11_nvme0n1p1.img
   ```

3. Checks, without root:

   ```
   img=~/.local/share/efi_system_partition/2026-12-11_nvme0n1p1.img
   stat -c %s "$img"
   sha256sum "$img"
   fsck.fat -n "$img"
   ```

   The size equals 157,286,400 bytes (307,200 sectors of 512 bytes). `fsck.fat` reports 49,368/74,752 clusters and no error besides the dirty bit (ARCH F14).
   `fsck.fat -n -l "$img" | grep -i -F _boot.ttf` lists the fonts inside the image. FAT stores the four CJK fonts under upper-case short names (`CHS_BOOT.TTF`), which the mount option `shortname=winnt` shows in lower case, so the search must ignore case.

4. Restore one file: `sudo mount -o ro,loop ~/.local/share/efi_system_partition/2026-12-11_nvme0n1p1.img /mnt`, copy the file back below `/boot/efi`, `sudo umount /mnt`.
   Restore the partition: `sudo umount /boot/efi`, `sudo dd if=~/.local/share/efi_system_partition/2026-12-11_nvme0n1p1.img of=/dev/nvme0n1p1 bs=1M conv=fsync`, `sudo mount /boot/efi`.

## 4. Removal (PLAN unit 5)

1. Option A (ARCH §7):

   ```
   sudo rm -v /boot/efi/EFI/Microsoft/Boot/Fonts/chs_boot.ttf /boot/efi/EFI/Microsoft/Boot/Fonts/cht_boot.ttf /boot/efi/EFI/Microsoft/Boot/Fonts/jpn_boot.ttf /boot/efi/EFI/Microsoft/Boot/Fonts/kor_boot.ttf
   ```

2. Option B:

   ```
   sudo rm -v /boot/efi/EFI/dell/bios/recovery/BIOS_PRE.rcv
   ```

3. Check: §1 item 1 gives at least 60,000,000 free bytes: 63,930,368 after A, 74,782,720 after B, 86,726,656 after both.

## 5. BIOS update (PLAN unit 6)

1. Connect AC power: the device carries the flag `require-ac`.
2. Keep the BitLocker recovery key of the Windows volume at hand (ARCH R2).
3. Record F (§1 item 1).
4. Run `fwupdmgr update`, or start the update in GNOME Software, and reboot when asked. The firmware applies the capsule during the reboot.
5. Checks: `fwupdmgr get-devices` shows System Firmware 1.40.0; `fwupdmgr get-history` shows `Success`; F after the update (§1 item 1); the listing of §2, repeated into `logs/<date>_esp_inventory.txt`, shows the recovery files that the firmware wrote.
