# INSTR

Commands run from `~/Projects/dotfiles/openwrt`. `./openwrt.sh` without
arguments prints its usage.

## 1. Connect

1. `./openwrt.sh up`: takes an address in 192.168.2.0/24 from the router on
   `enp115s0u2u4`, then prints it and the route of 1.1.1.1, which must name
   `wlp0s20f3`. Another adapter: `./openwrt.sh up INTERFACE`.
2. `./openwrt.sh ssh` opens a root shell; `./openwrt.sh ssh 'COMMAND'` runs one
   command.
3. Web interface: http://192.168.2.1
4. `./openwrt.sh down` removes the link.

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

1. Read the status LEDs (ARCH.md §4).
2. All three on: the bootloader waits. `./openwrt.sh console 3 '\x03'` must
   answer `OpenWrt One>`. Then `./openwrt.sh console 100 'run bootcmd\r'` boots
   OpenWrt and shows the boot log.
3. In the bootloader menu, send only Ctrl-C.

## 4. Back up

`./openwrt.sh backup DIRECTORY` writes a configuration archive outside this
repository, for example `~/Downloads/openwrt_uplink/backup`, and prints its
SHA-256.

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
