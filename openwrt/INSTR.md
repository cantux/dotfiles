# INSTR

Commands run from `~/Projects/dotfiles/openwrt`. `./openwrt.sh` without
arguments prints its usage.

## 1. Connect

1. `./openwrt.sh up` saves the profile and takes an address in 192.168.2.0/24
   from the router on `enp115s0u2u4`. It then prints the address and the route
   of 1.1.1.1, which must name `wlp0s20f3`. Another adapter:
   `./openwrt.sh up INTERFACE`.
   - One run suffices. NetworkManager re-activates the saved profile whenever
     the cable or the dock reconnects, after resume and at boot.
2. `./openwrt.sh ssh` opens a root shell; `./openwrt.sh ssh 'COMMAND'` runs one
   command.
3. Web interface: http://192.168.2.1
4. `./openwrt.sh down` removes the saved profile, and with it the automatic
   re-activation.
5. A missing link shows two symptoms: http://192.168.2.1 times out, and
   `ip route get 192.168.2.1` names `wlp0s20f3`. Check two things:
   - `nmcli -g connection.autoconnect connection show openwrt-mgmt` must
     print `yes`;
   - `ip -brief link` must list `enp115s0u2u4`.

   `./openwrt.sh up` repairs both.

## 2. Serial console

1. Grant access to the console, and stop ModemManager, which would type into
   it. The grant lasts until the console is re-plugged, the mask until reboot:

       sudo setfacl -m u:ctuk:rw /dev/ttyACM0
       sudo systemctl mask --runtime --now ModemManager

2. `./openwrt.sh console 3` reads for 3 s. `./openwrt.sh console 3 '\x03'`
   sends Ctrl-C first, and `./openwrt.sh console 3 '\r'` sends Enter. Output is
   also appended to `~/.local/state/openwrt/console.log`.
3. Restore ModemManager:
   `sudo systemctl unmask --runtime ModemManager && sudo systemctl start ModemManager`.

## 3. Recovery when the router does not answer

1. Rule out the laptop first.
   - `ip route get 192.168.2.1` must name `enp115s0u2u4`; otherwise run
     `./openwrt.sh up`.
   - `ping 192.168.1.166`, the router's uplink address on the home Wi-Fi,
     answers while the router runs.
2. Read the status LEDs (ARCH.md §4).
3. All three on: the bootloader waits. `./openwrt.sh console 3 '\x03'` must
   answer `OpenWrt One>`. Then `./openwrt.sh console 100 'run bootcmd\r'` boots
   OpenWrt and shows the boot log.
4. In the bootloader menu, send only Ctrl-C.

## 4. Back up

1. Create the keyring entry once. The command generates a random 256-bit
   passphrase and stores it without displaying it:

       head -c 32 /dev/urandom | base64 -w0 | secret-tool store --label='dotfiles: OpenWrt backup encryption' application dotfiles purpose openwrt-backup

   Then copy the passphrase into your password manager: open Passwords and
   Keys → Login → "dotfiles: OpenWrt backup encryption" → show the password.
   Without that copy, the encrypted files on GitHub cannot be recovered once
   this laptop is lost.

   Then seal the passphrase for the scripts, once and in the desktop session:
   `./openwrt.sh seal`. This writes
   `~/.local/share/openwrt/backup-passphrase.cred`, which the TPM2 unseals
   in any session, SSH included. Repeat `seal` after a TPM clear, a
   motherboard swap or a reinstall.
2. `./openwrt.sh backup` writes a configuration archive into
   `~/.local/share/openwrt/backup`, readable by its owner only, and prints its
   SHA-256.
   - It then writes the encrypted copy `openwrt/backup/<name>.tar.gz.gpg`,
     and checks that the copy decrypts to the same bytes. Commit that copy.
   - `./openwrt.sh backup DIRECTORY` writes elsewhere, never inside this
     repository, and encrypts nothing.
3. `./openwrt.sh encrypt` encrypts every archive in the local directory that
   has no encrypted copy yet. Use it after `seal`, or after a backup that
   found no credential.
4. `sudo ./sync.sh --decrypt` (or `./sync.sh --decrypt`) restores every
   archive of `openwrt/backup/` that is missing locally. It works in any
   session, SSH included, because the passphrase comes from the sealed
   credential. It ends with one line, `restored N; M already present`.
   `encrypt` ends the same way.

## 5. Change the configuration under a rollback timer

1. `./openwrt.sh ssh 'cat > /tmp/rollback.sh' < rollback.sh`
2. `./openwrt.sh ssh 'rm -rf /tmp/config.rollback && cp -a /etc/config /tmp/config.rollback && touch /tmp/rollback.armed && setsid sh /tmp/rollback.sh 300 </dev/null >/dev/null 2>&1 &'`
3. Make the change, for example `uci set ...`, `uci commit`, `reload_config`,
   and verify it within 300 s.
4. Confirm: `./openwrt.sh ssh 'rm -f /tmp/rollback.armed'`. Without the
   confirmation the router restores the copy and reboots.

## 6. Wi-Fi passphrase of "OpenWrt-One"

1. LuCI: Network → Wireless → row "OpenWrt-One" → Edit → Interface
   Configuration → Wireless Security → Key → Save → Save & Apply.
2. Shell: `./openwrt.sh ssh`, then
   `uci set wireless.default_radio0.key='NEW-PASSPHRASE'`,
   `uci commit wireless`, `wifi reload`.
3. The passphrase has 8 to 63 characters. Connected Wi-Fi clients must rejoin
   with the new passphrase; the wired management link is unaffected.

## 7. New host key after a reflash or reset

`ssh` refuses with a host-key mismatch. Read the router's key on the console
with `dropbearkey -y -f /etc/dropbear/dropbear_ed25519_host_key`, compare its
fingerprint with the one that `ssh-keyscan` reports, then replace the line:

    ssh-keyscan -t ed25519 192.168.2.1 | sed 's/^[^ ]*/openwrt-one/' > known_hosts

## 8. Power off and on

1. Unplug the power supply to switch the router off. The settings are on flash
   and no change is pending, so nothing is lost. Never cut power while
   settings or firmware are being written. `./openwrt.sh ssh poweroff` halts
   the router first, but the router then stays off until its power is cycled.
2. At power-on the bootloader waits 3 s, then starts OpenWrt. Any byte that
   arrives on the USB-C console during those 3 s stops the boot at the
   bootloader prompt, and all three LEDs stay on. ModemManager sends such
   bytes. While the router boots, keep the console unplugged or ModemManager
   masked (§2).
3. The station joins the home Wi-Fi about 21 s after the kernel starts
   (observed once, Evidence 12). "OpenWrt-One" starts after the station
   connects (ARCH.md §2 item 5).
4. The laptop's saved profile takes an address once the router answers DHCP
   (§1). The router keeps its DHCP leases in RAM, so after a power cycle the
   laptop may receive an address other than 192.168.2.170.
