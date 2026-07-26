#!/bin/sh
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
if grep -F 'perl' "$root/herdr-lifecycle-adapter" >/dev/null; then
  exit 1
fi
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin"

cat > "$tmp/bin/real-cflx" <<'EOF'
#!/bin/sh
printf '%s\n' "$@" > "$TEST_TMP/args"
printf '%s\n' "${HERDR_ENV-unset}" > "$TEST_TMP/herdr-env"
printf '%s\n' "${HERDR_PANE_ID-unset}" > "$TEST_TMP/herdr-pane"
if [ -n "${CFLX_TEST_SIGNAL_FILE:-}" ]; then
  trap 'printf TERM > "$CFLX_TEST_SIGNAL_FILE"; exit 143' TERM
  : > "$CFLX_TEST_SIGNAL_FILE.ready"
  while :; do sleep 1; done
fi
if [ -n "${CFLX_TEST_READY_FILE:-}" ]; then
  while [ ! -e "$CFLX_TEST_READY_FILE" ]; do sleep 0.01; done
fi
exit "${CFLX_TEST_STATUS:-0}"
EOF
cat > "$tmp/bin/herdr" <<'EOF'
#!/bin/sh
if [ -e "$TEST_TMP/herdr-hang" ]; then
  sleep 5
fi
if [ "$1 $2" = "pane read" ]; then
  printf '%s\n' "$*" >> "$TEST_TMP/read-calls"
  [ ! -e "$TEST_TMP/read-fail" ] || exit 1
  [ -r "$TEST_TMP/screen" ] && cat "$TEST_TMP/screen"
  exit 0
fi
printf '%s\n' "$*" >> "$TEST_TMP/herdr-calls"
case "$1 $2" in
  "pane release-agent")
    if [ -e "$TEST_TMP/release-fail" ]; then
      rm "$TEST_TMP/release-fail"
      exit 1
    fi
    ;;
esac
exit 0
EOF
chmod +x "$tmp/bin/real-cflx" "$tmp/bin/herdr"
PATH=$tmp/bin:$PATH
export PATH

wait_for() {
  expected=$1
  file=$2
  minimum=${3:-1}
  attempts=0
  while [ "$attempts" -lt 100 ]; do
    matches=$(grep -F -c -- "$expected" "$file" 2>/dev/null || true)
    [ "$matches" -ge "$minimum" ] && return 0
    sleep 0.01
    attempts=$((attempts + 1))
  done
  return 1
}

run_tui() {
  TEST_TMP=$tmp CFLX_HERDR_POLL_INTERVAL=0.02 CFLX_HERDR_REAL_CFLX=$tmp/bin/real-cflx \
    HERDR_ENV=1 HERDR_SOCKET_PATH=$tmp/socket HERDR_PANE_ID=w1:p2 HERDR_BIN_PATH=$tmp/bin/herdr \
    "$root/cflx" tui "$@"
}

wait_for_release() {
  source=$1
  wait_for "pane release-agent w1:p2 --source $source --agent cflx" "$tmp/herdr-calls"
}

: > "$tmp/herdr-calls"
run_tui --web
source=$(sed -n '1s/.*--source \([^ ]*\).*/\1/p' "$tmp/herdr-calls")
case "$source" in custom:tumf.cflx.*) ;; *) exit 1 ;; esac
wait_for_release "$source"
[ "$(sed -n '1p' "$tmp/herdr-calls")" = "pane report-agent w1:p2 --source $source --agent cflx --state working" ]
[ "$(tail -n 1 "$tmp/herdr-calls")" = "pane release-agent w1:p2 --source $source --agent cflx" ]
[ "$(sed -n '1p' "$tmp/args")" = "tui" ]
[ "$(sed -n '2p' "$tmp/args")" = "--web" ]
[ "$(cat "$tmp/herdr-env")" = unset ]
[ "$(cat "$tmp/herdr-pane")" = unset ]
grep -F "pane read w1:p2 --source detection" "$tmp/read-calls" >/dev/null

rm -f "$tmp/herdr-calls" "$tmp/read-calls"
TEST_TMP=$tmp CFLX_HERDR_REAL_CFLX=$tmp/bin/real-cflx HERDR_ENV=1 HERDR_SOCKET_PATH=$tmp/socket HERDR_PANE_ID=w1:p2 HERDR_BIN_PATH=$tmp/bin/herdr "$root/cflx" --version
[ ! -e "$tmp/herdr-calls" ]

: > "$tmp/herdr-calls"
set +e
TEST_TMP=$tmp CFLX_TEST_STATUS=17 CFLX_HERDR_POLL_INTERVAL=0.02 CFLX_HERDR_REAL_CFLX=$tmp/bin/real-cflx HERDR_ENV=1 HERDR_SOCKET_PATH=$tmp/socket HERDR_PANE_ID=w1:p2 HERDR_BIN_PATH=$tmp/bin/herdr "$root/cflx"
status=$?
set -e
[ "$status" -eq 17 ]
source=$(sed -n '1s/.*--source \([^ ]*\).*/\1/p' "$tmp/herdr-calls")
wait_for_release "$source"

: > "$tmp/herdr-calls"
: > "$tmp/read-calls"
ready_file=$tmp/finish
printf '%s\n' 'Conflux  [Ready]' > "$tmp/screen"
TEST_TMP=$tmp CFLX_TEST_READY_FILE=$ready_file CFLX_HERDR_POLL_INTERVAL=0.02 CFLX_HERDR_REAL_CFLX=$tmp/bin/real-cflx HERDR_ENV=1 HERDR_SOCKET_PATH=$tmp/socket HERDR_PANE_ID=w1:p2 HERDR_BIN_PATH=$tmp/bin/herdr "$root/cflx" tui &
wrapper_pid=$!
wait_for "--state idle" "$tmp/herdr-calls"
printf '%s\n' 'Conflux  [Running 1]' > "$tmp/screen"
wait_for "--state working" "$tmp/herdr-calls" 2
printf '%s\n' 'Conflux  [Confirm Kill]' > "$tmp/screen"
wait_for "--state blocked" "$tmp/herdr-calls"
printf '%s\n' 'Conflux' > "$tmp/screen"
wait_for "--state unknown" "$tmp/herdr-calls"
: > "$tmp/read-fail"
sleep 0.05
case "$(tail -n 1 "$tmp/herdr-calls")" in *"--state unknown") ;; *) exit 1 ;; esac
rm "$tmp/read-fail"
: > "$tmp/release-fail"
: > "$ready_file"
wait "$wrapper_pid"
source=$(sed -n '1s/.*--source \([^ ]*\).*/\1/p' "$tmp/herdr-calls")
wait_for_release "$source"
[ "$(tail -n 1 "$tmp/herdr-calls")" = "pane release-agent w1:p2 --source $source --agent cflx" ]
[ ! -e "$tmp/release-fail" ]

: > "$tmp/herdr-calls"
signal_file=$tmp/child-signal
TEST_TMP=$tmp CFLX_TEST_SIGNAL_FILE=$signal_file CFLX_HERDR_POLL_INTERVAL=0.02 CFLX_HERDR_REAL_CFLX=$tmp/bin/real-cflx HERDR_ENV=1 HERDR_SOCKET_PATH=$tmp/socket HERDR_PANE_ID=w1:p2 HERDR_BIN_PATH=$tmp/bin/herdr "$root/cflx" tui &
signal_wrapper=$!
attempts=0
while [ ! -e "$signal_file.ready" ] && [ "$attempts" -lt 100 ]; do sleep 0.01; attempts=$((attempts + 1)); done
[ -e "$signal_file.ready" ]
kill -TERM "$signal_wrapper"
set +e
wait "$signal_wrapper"
signal_status=$?
set -e
[ "$signal_status" -eq 143 ]
[ "$(cat "$signal_file")" = TERM ]
source=$(sed -n '1s/.*--source \([^ ]*\).*/\1/p' "$tmp/herdr-calls")
wait_for_release "$source"

TEST_TMP=$tmp CFLX_HERDR_POLL_INTERVAL=0.02 CFLX_HERDR_REAL_CFLX=$tmp/bin/real-cflx \
  HERDR_ENV=1 HERDR_SOCKET_PATH=$tmp/socket HERDR_PANE_ID=w1:p2 HERDR_BIN_PATH=$tmp/bin/herdr \
  "$root/cflx" --version
[ "$(cat "$tmp/args")" = "--version" ]

: > "$tmp/herdr-calls"
printf '%s\n' \
  '{"protocol_version":1,"sequence":1,"kind":"process_started","mode":"tui","pid":123}' \
  '{"protocol_version":1,"sequence":2,"kind":"state_changed","mode":"tui","pid":123,"state":"idle"}' \
  '{"protocol_version":1,"sequence":3,"kind":"state_changed","mode":"tui","pid":123,"state":"working"}' \
  '{"protocol_version":1,"sequence":4,"kind":"state_changed","mode":"tui","pid":123,"state":"blocked"}' \
  '{"protocol_version":1,"sequence":5,"kind":"unknown","mode":"tui","pid":123}' \
  '{"protocol_version":1,"sequence":6,"kind":"process_stopping","mode":"tui","pid":123}' |
  TEST_TMP=$tmp HERDR_ENV=1 HERDR_SOCKET_PATH=$tmp/socket HERDR_PANE_ID=w1:p2 HERDR_BIN_PATH=$tmp/bin/herdr "$root/herdr-lifecycle-adapter"
[ "$(sed -n '1p' "$tmp/herdr-calls")" = "pane report-agent w1:p2 --source herdr:cflx --agent cflx --state idle" ]
[ "$(sed -n '2p' "$tmp/herdr-calls")" = "pane report-agent w1:p2 --source herdr:cflx --agent cflx --state working" ]
[ "$(sed -n '3p' "$tmp/herdr-calls")" = "pane report-agent w1:p2 --source herdr:cflx --agent cflx --state blocked" ]
[ "$(sed -n '4p' "$tmp/herdr-calls")" = "pane release-agent w1:p2 --source herdr:cflx --agent cflx" ]
[ "$(wc -l < "$tmp/herdr-calls" | tr -d ' ')" = 4 ]

mkdir "$tmp/noop"
printf '%s\n' '{"protocol_version":1,"seq":1,"event":"state_changed","mode":"tui","pid":123,"state":"idle"}' |
  TEST_TMP=$tmp/noop HERDR_ENV=0 HERDR_BIN_PATH=$tmp/bin/herdr "$root/herdr-lifecycle-adapter"
[ ! -e "$tmp/noop/herdr-calls" ]

: > "$tmp/herdr-calls"
printf '%s\n' 'not-json' '{"protocol_version":2,"seq":1,"event":"state_changed","mode":"tui","pid":123,"state":"idle"}' |
  TEST_TMP=$tmp HERDR_ENV=1 HERDR_SOCKET_PATH=$tmp/socket HERDR_PANE_ID=w1:p2 HERDR_BIN_PATH=$tmp/bin/herdr "$root/herdr-lifecycle-adapter"
[ ! -s "$tmp/herdr-calls" ]

: > "$tmp/herdr-calls"
TEST_TMP=$tmp HERDR_BIN_PATH=$tmp/bin/herdr "$root/install.sh"
physical_root=$(CDPATH= cd -- "$root" && pwd -P)
[ "$(cat "$tmp/herdr-calls")" = "plugin link $physical_root" ]
: > "$tmp/herdr-calls"
TEST_TMP=$tmp HERDR_BIN_PATH=$tmp/bin/herdr "$root/uninstall.sh"
[ "$(cat "$tmp/herdr-calls")" = "plugin unlink tumf.cflx" ]

printf '%s\n' "ok"
