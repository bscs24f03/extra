#!/bin/sh
set -eu
cd "$(dirname "$0")"
engine=${GODOT:-"$HOME/.local/bin/godot-4.5.1"}
port=${PORT:-17432}
log=$(mktemp)
"$engine" --headless --path . -- --server --smoke --address=127.0.0.1 --port="$port" >"$log" 2>&1 &
pid=$!
cleanup() {
    kill "$pid" 2>/dev/null || :
    wait "$pid" 2>/dev/null || :
    cat "$log"
    rm -f "$log"
}
trap cleanup EXIT
for i in $(seq 1 100); do
    grep -q '^PASS server' "$log" && break
    kill -0 "$pid" || exit 1
    sleep 0.1
done
grep -q '^PASS server' "$log"
timeout 15 "$engine" --headless --path . -- --smoke --address=127.0.0.1 --port="$port"
grep -q '^PEER ' "$log"
