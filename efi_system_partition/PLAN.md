# PLAN

## Goal

The owner's words (2026-12-11): "when I tried to run auto software update and install secure boot image I had the following error: /boot/efi does not have sufficient space, required 59.2 MB, need additional 7.3 MB. it's likely because there are one too many kernel images currently occupying space there. remove the unused and old ones so we can get newer, well find the root cause first and confirm this is really the issue first of course and report back or interview me if need be".

## Units

| # | Unit | Check that shows it done | State |
|---|---|---|---|
| 1 | Diagnosis without root: location of the kernels, the failed update, fwupd's free-space rule, the ESP's free space | ARCH.md committed; the rule reproduces both numbers of the error (ARCH §3) | done |
| 2 | ESP inventory as root (INSTR §2) | `logs/2026-12-11_esp_inventory.txt` committed; the listed entries account for the 101,105,664 bytes in use, or `fsck.fat -n` names the difference; every top-level directory has an owner | open: the owner runs one `sudo` command |
| 3 | Removal list | the owner's decision in WORKLOG.md; the list frees at least 8,013,568 bytes (ARCH §3 step 5) and respects I2 | open |
| 4 | Backup image of the ESP | the image's SHA-256 in WORKLOG.md; `fsck.fat -n` on the image reports no error | open |
| 5 | Removal | `stat -f /boot/efi` shows at least 60,000,000 bytes free | open |
| 6 | BIOS update 1.39.0 → 1.40.0 | after the reboot, `fwupdmgr get-devices` shows System Firmware 1.40.0; F before and after recorded (ARCH R3) | open |
