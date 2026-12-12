#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
QUOTED_UUID="'appindicatorsupport@rgcjonas.gmail.com'"
STUB_DIR="$(mktemp -d)"
trap 'rm -rf "$STUB_DIR"' EXIT

cat > "$STUB_DIR/gsettings" <<'EOF'
#!/usr/bin/env bash
if [ "$1" = "get" ]; then
  cat "$GSETTINGS_STATE"
else
  printf '%s' "$4" > "$GSETTINGS_STATE"
fi
EOF
printf '#!/usr/bin/env bash\nexit 0\n' > "$STUB_DIR/rpm"
printf '#!/usr/bin/env bash\nexit 0\n' > "$STUB_DIR/sudo"
chmod +x "$STUB_DIR/gsettings" "$STUB_DIR/rpm" "$STUB_DIR/sudo"

failures=0

run_install() {
  GSETTINGS_STATE="$STUB_DIR/state" PATH="$STUB_DIR:$PATH" \
    "$SCRIPT_DIR/install.sh" "$@" > /dev/null
}

check() {
  local mode="$1"
  local initial_list="$2"
  local expected_list="$3"
  printf '%s' "$initial_list" > "$STUB_DIR/state"
  if [ "$mode" = "undo" ]; then
    run_install --undo
  else
    run_install
  fi
  local result_list
  result_list="$(cat "$STUB_DIR/state")"
  if [ "$result_list" = "$expected_list" ]; then
    echo "PASS $mode: $initial_list -> $result_list"
  else
    echo "FAIL $mode: $initial_list -> $result_list, expected $expected_list"
    failures=$((failures + 1))
  fi
}

check install "@as []" "[$QUOTED_UUID]"
check install "['a@x']" "['a@x', $QUOTED_UUID]"
check install "['a@x', $QUOTED_UUID]" "['a@x', $QUOTED_UUID]"
check undo "['a@x', $QUOTED_UUID]" "['a@x']"
check undo "[$QUOTED_UUID, 'b@x']" "['b@x']"
check undo "['a@x', $QUOTED_UUID, 'b@x']" "['a@x', 'b@x']"
check undo "[$QUOTED_UUID]" "[]"
check undo "['a@x']" "['a@x']"

echo "failures: $failures"
[ "$failures" -eq 0 ]
