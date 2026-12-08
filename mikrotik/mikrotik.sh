#!/usr/bin/env bash
set -euo pipefail

readonly profile="mikrotik-mgmt"
readonly interface="${MIKROTIK_INTERFACE:-enp115s0u2u1u3}"
readonly version="${MIKROTIK_VERSION:-7.25.2}"
readonly install_directory="${XDG_DATA_HOME:-${HOME}/.local/share}/mikrotik/${version}"
readonly download_url="https://download.mikrotik.com/routeros/${version}"
readonly netinstall_archive="netinstall-${version}.tar.gz"
readonly package_files=("routeros-${version}-arm.npk" "wifi-qcom-${version}-arm.npk")
readonly install_address="192.168.88.2/24"
readonly client_address="192.168.88.3"
readonly router="192.168.88.1"
readonly dhcp_timeout_infinity=2147483647

usage() {
  cat <<EOF
usage: $(basename "$0") COMMAND
  fetch        download ${netinstall_archive} and ${package_files[*]}
               into ${install_directory}, unpack netinstall-cli, print SHA-256
  up           start the management link on ${interface}: DHCP without a time limit,
               no default route, no DNS, route metric 1000; it lives in memory until reboot
  netinstall   give the link ${install_address} in the trusted firewall zone, then run
               netinstall-cli through sudo with the default configuration (cable in ether1)
  after        return the link to DHCP and the default zone (cable in ether2), wait up to
               90 s for a lease and ping ${router}
  status       link state, address, neighbours, and the route to the internet
EOF
}

create_profile() {
  nmcli connection delete "${profile}" >/dev/null 2>&1 || true
  nmcli connection add type ethernet con-name "${profile}" ifname "${interface}" save no \
    connection.autoconnect yes connection.lldp enable-rx \
    ipv4.method auto ipv4.may-fail yes ipv4.dhcp-timeout "${dhcp_timeout_infinity}" \
    ipv4.never-default yes ipv4.ignore-auto-dns yes ipv4.ignore-auto-routes yes \
    ipv4.route-metric 1000 \
    ipv6.method link-local ipv6.route-metric 1000 >/dev/null
}

profile_exists() {
  nmcli -t -f NAME connection show | grep -qx "${profile}"
}

status() {
  nmcli -f GENERAL.STATE device show "${interface}"
  ip -4 -brief address show dev "${interface}"
  if profile_exists; then
    nmcli -f ipv4.method,connection.zone connection show "${profile}"
  fi
  ip -6 neigh show dev "${interface}"
  ip route get 1.1.1.1 | head -n 1
}

fetch() {
  local file
  mkdir -p "${install_directory}/netinstall"
  for file in "${netinstall_archive}" "${package_files[@]}"; do
    if [[ ! -s "${install_directory}/${file}" ]]; then
      curl -fsSL --retry 3 -o "${install_directory}/${file}" "${download_url}/${file}"
    fi
  done
  tar -xzf "${install_directory}/${netinstall_archive}" -C "${install_directory}/netinstall"
  cd "${install_directory}"
  sha256sum "${netinstall_archive}" "${package_files[@]}" netinstall/netinstall-cli
}

wait_for_lease() {
  local -r limit="$1"
  local second
  for (( second = 1; second <= limit; second++ )); do
    if ip -4 -o address show dev "${interface}" | grep -q inet; then
      return 0
    fi
    sleep 1
  done
  echo "no IPv4 address on ${interface} after ${limit} s" >&2
  return 1
}

link_up() {
  create_profile
  nmcli --wait 45 connection up "${profile}" >/dev/null
  wait_for_lease 25 || true
  status
}

run_netinstall() {
  local -r tool="${install_directory}/netinstall/netinstall-cli"
  local file
  if [[ ! -x "${tool}" ]]; then
    echo "missing ${tool}; run '$(basename "$0") fetch' first" >&2
    exit 1
  fi
  for file in "${package_files[@]}"; do
    if [[ ! -s "${install_directory}/${file}" ]]; then
      echo "missing ${install_directory}/${file}; run '$(basename "$0") fetch' first" >&2
      exit 1
    fi
  done
  if ! profile_exists; then
    create_profile
  fi
  nmcli connection modify --temporary "${profile}" connection.autoconnect yes \
    ipv4.method manual ipv4.addresses "${install_address}" connection.zone trusted
  nmcli --wait 30 connection up "${profile}" >/dev/null
  ip -4 -brief address show dev "${interface}"
  echo "Power the router off and on; 1-2 s after power-on press Reset and hold it"
  echo "until netinstall-cli reports the router. Netinstall erases the router's configuration."
  cd "${install_directory}"
  sudo "${tool}" -r -i "${interface}" -a "${client_address}" "${package_files[@]}"
}

after_install() {
  nmcli connection modify --temporary "${profile}" connection.autoconnect yes \
    ipv4.method auto ipv4.addresses "" ipv4.dhcp-timeout "${dhcp_timeout_infinity}" \
    connection.zone ""
  nmcli --wait 45 connection up "${profile}" >/dev/null
  if ! wait_for_lease 90; then
    echo "After the reinstall, ether1 is the router's Internet port and gives no address." >&2
    echo "Move the laptop's cable to ether2-ether8 and run '$(basename "$0") after' again." >&2
    exit 1
  fi
  status
  ping -c 2 -W 2 "${router}"
}

main() {
  case "${1:-}" in
    fetch) fetch ;;
    up) link_up ;;
    netinstall) run_netinstall ;;
    after) after_install ;;
    status) status ;;
    *)
      usage
      exit 2
      ;;
  esac
}

main "$@"
