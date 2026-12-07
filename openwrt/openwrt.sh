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
                            the archive holds secrets and is readable by its owner only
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
    *)
      usage
      exit 2
      ;;
  esac
}

main "$@"
