#!/usr/bin/env bash
set -euo pipefail

topic_dir="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
readonly topic_dir
readonly profile="openwrt-mgmt"
readonly router="${OPENWRT_ROUTER:-192.168.2.1}"
readonly default_interface="${OPENWRT_INTERFACE:-enp115s0u2u4}"
readonly console_device="${OPENWRT_CONSOLE:-/dev/ttyACM0}"
readonly console_log="${XDG_STATE_HOME:-${HOME}/.local/state}/openwrt/console.log"
readonly backup_directory="${XDG_DATA_HOME:-${HOME}/.local/share}/openwrt/backup"
readonly encrypted_directory="${topic_dir}/backup"
readonly secret_attributes=(application dotfiles purpose openwrt-backup)
readonly ssh_options=(
  -F /dev/null
  -o HostKeyAlias=openwrt-one
  -o "UserKnownHostsFile=${topic_dir}/known_hosts"
  -o StrictHostKeyChecking=yes
  -o ServerAliveInterval=2
  -o ServerAliveCountMax=3
)

usage() {
  cat <<EOF
usage: $(basename "$0") COMMAND
  up [INTERFACE]            save and start the management link on INTERFACE (default ${default_interface});
                            NetworkManager restarts it whenever the cable or dock reconnects
  down                      remove the saved management link
  ssh [COMMAND...]          shell or command as root@${router}
  console SECONDS [BYTES]   read the serial console for SECONDS, after sending BYTES (printf %b)
  backup [DIRECTORY]        configuration archive into DIRECTORY (default ${backup_directory});
                            the archive holds secrets and is readable by its owner only;
                            in the default directory it is also encrypted into ${encrypted_directory}
  encrypt                   encrypt each archive of ${backup_directory}
                            that has no copy in ${encrypted_directory}
  decrypt                   restore each archive of ${encrypted_directory}
                            that is missing from ${backup_directory}; under sudo it runs as the invoking user
EOF
}

link_up() {
  local -r interface="${1:-${default_interface}}"
  nmcli connection delete "${profile}" >/dev/null 2>&1 || true
  nmcli connection add type ethernet con-name "${profile}" ifname "${interface}" \
    connection.autoconnect yes \
    ipv4.method auto ipv4.may-fail no ipv4.dhcp-timeout 20 \
    ipv4.never-default yes ipv4.ignore-auto-dns yes ipv4.ignore-auto-routes yes \
    ipv6.method link-local >/dev/null
  nmcli --wait 30 connection up "${profile}"
  ip -4 -brief address show dev "${interface}"
  ip route get 1.1.1.1 | head -n 1
}

link_down() {
  nmcli connection delete "${profile}"
}

read_console() {
  if (( $# < 1 )); then
    usage
    exit 2
  fi
  local -r seconds="$1"
  local -r payload="${2:-}"
  mkdir -p "$(dirname "${console_log}")"
  stty -F "${console_device}" 115200 cs8 -cstopb -parenb clocal -crtscts raw -echo -hupcl
  exec 3<>"${console_device}"
  printf '\n===== %s send %q\n' "$(date -Iseconds)" "${payload}" >> "${console_log}"
  timeout "${seconds}" cat <&3 | tee -a "${console_log}" &
  local -r reader_pid=$!
  if [[ -n "${payload}" ]]; then
    printf '%b' "${payload}" >&3
  fi
  wait "${reader_pid}" || true
}

backup() {
  if (( $# > 1 )); then
    usage
    exit 2
  fi
  umask 077
  local -r directory="$(readlink -m "${1:-${backup_directory}}")"
  local -r repository="$(readlink -f "${topic_dir}/..")"
  if [[ "${directory}/" == "${repository}/"* ]]; then
    echo "refusing: ${directory} lies inside the dotfiles repository, and the archive holds secrets" >&2
    exit 1
  fi
  mkdir -p "${directory}"
  local -r archive="${directory}/openwrt-one-$(date +%F-%H%M%S).tar.gz"
  ssh "${ssh_options[@]}" "root@${router}" 'sysupgrade -b -' > "${archive}"
  sha256sum "${archive}"
  if [[ "${directory}" != "$(readlink -m "${backup_directory}")" ]]; then
    return
  fi
  if secret-tool lookup "${secret_attributes[@]}" > /dev/null 2>&1; then
    encrypt_backups
  else
    echo "not encrypted: no keyring entry (INSTR.md §4); run '$(basename "$0") encrypt' once it exists" >&2
  fi
}

read_passphrase() {
  local secret
  if ! secret="$(secret-tool lookup "${secret_attributes[@]}")" || [[ -z "${secret}" ]]; then
    echo "missing keyring entry: secret-tool lookup ${secret_attributes[*]} (INSTR.md §4)" >&2
    exit 1
  fi
  printf '%s' "${secret}"
}

gpg_with_passphrase() {
  local -r secret="$1"
  shift
  printf '%s' "${secret}" | gpg --batch --quiet --no-symkey-cache --pinentry-mode loopback \
    --passphrase-fd 0 "$@"
}

encrypt_backups() {
  local secret
  secret="$(read_passphrase)"
  mkdir -p "${encrypted_directory}"
  local archive target
  for archive in "${backup_directory}"/*.tar.gz; do
    if [[ ! -e "${archive}" ]]; then
      continue
    fi
    target="${encrypted_directory}/$(basename "${archive}").gpg"
    if [[ -e "${target}" ]]; then
      continue
    fi
    gpg_with_passphrase "${secret}" --yes --symmetric --cipher-algo AES256 \
      --s2k-mode 3 --s2k-digest-algo SHA512 --s2k-count 65011712 \
      --output "${target}" "${archive}"
    if ! gpg_with_passphrase "${secret}" --decrypt "${target}" | cmp -s - "${archive}"; then
      rm -f "${target}"
      echo "removed ${target}: it did not decrypt to ${archive}" >&2
      exit 1
    fi
    echo "encrypted ${target}"
  done
}

decrypt_backups() {
  if (( EUID == 0 )); then
    if [[ -z "${SUDO_USER:-}" ]]; then
      echo "run as the owner of the backups, or through sudo" >&2
      exit 1
    fi
    local owner_uid owner_home
    owner_uid="$(id -u "${SUDO_USER}")"
    owner_home="$(getent passwd "${SUDO_USER}" | cut -d: -f6)"
    exec runuser -u "${SUDO_USER}" -- env -i HOME="${owner_home}" USER="${SUDO_USER}" \
      PATH=/usr/local/bin:/usr/bin:/bin XDG_RUNTIME_DIR="/run/user/${owner_uid}" \
      DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/${owner_uid}/bus" \
      "${topic_dir}/openwrt.sh" decrypt
  fi
  umask 077
  local secret
  secret="$(read_passphrase)"
  mkdir -p "${backup_directory}"
  local encrypted target
  for encrypted in "${encrypted_directory}"/*.tar.gz.gpg; do
    if [[ ! -e "${encrypted}" ]]; then
      continue
    fi
    target="${backup_directory}/$(basename "${encrypted}" .gpg)"
    if [[ -e "${target}" ]]; then
      continue
    fi
    gpg_with_passphrase "${secret}" --decrypt --output "${target}" "${encrypted}"
    if ! tar -tzf "${target}" > /dev/null; then
      rm -f "${target}"
      echo "removed ${target}: not a readable archive" >&2
      exit 1
    fi
    echo "decrypted ${target}"
  done
}

main() {
  local -r command="${1:-}"
  if (( $# > 0 )); then
    shift
  fi
  case "${command}" in
    up) link_up "$@" ;;
    down) link_down ;;
    ssh) exec ssh "${ssh_options[@]}" "root@${router}" "$@" ;;
    console) read_console "$@" ;;
    backup) backup "$@" ;;
    encrypt) encrypt_backups ;;
    decrypt) decrypt_backups ;;
    *)
      usage
      exit 2
      ;;
  esac
}

main "$@"
