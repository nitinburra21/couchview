#!/usr/bin/env bash
# Watch/control the Mac from anywhere: couchview on loopback, Tailscale in front.
# Why: notes/411-reaching-couchview-over-tailscale.md
# Usage: scripts/remote.sh [--bitrate MBPS] [--port N] [--test-pattern]
set -euo pipefail
cd "$(dirname "$0")/.."

TS=$(command -v tailscale || echo /Applications/Tailscale.app/Contents/MacOS/Tailscale)
[ -x "$TS" ] || { echo "Tailscale is not installed: brew install --cask tailscale, then sign in." >&2; exit 1; }

HOST=$("$TS" status --json | python3 -c 'import json,sys; s=json.load(sys.stdin); print(s["Self"]["DNSName"].rstrip(".") if s.get("BackendState")=="Running" else "")')
[ -n "$HOST" ] || { echo "Tailscale is not connected. Open the Tailscale app and sign in." >&2; exit 1; }

PORT=47900
args=("$@")
for i in "${!args[@]}"; do [ "${args[$i]}" = "--port" ] && PORT=${args[$((i+1))]}; done

# Max preset: home upload (~700 Mbps) is no limit; above ~35 keyframes grow and add latency spikes for little visible gain.
[[ " $* " == *" --bitrate "* ]] || set -- --bitrate 35 "$@"

[ -x .build/debug/couchview ] || swift build

# --dev-http binds 127.0.0.1 only: the sole way in is through Tailscale, which only your devices can join.
"$TS" serve --bg "$PORT"
cleanup() { "$TS" serve --https=443 off >/dev/null 2>&1 || true; kill "${CV:-}" 2>/dev/null || true; }
trap cleanup EXIT INT TERM

# -d keeps the display awake: with the screen off there is nothing to capture.
caffeinate -dis -w $$ &

LOG=$(mktemp -t couchview)
.build/debug/couchview --headless --dev-http "$@" >"$LOG" 2>&1 &
CV=$!

for _ in $(seq 50); do
  TOKEN=$(sed -n 's|.*127\.0\.0\.1:[0-9]*/#k=\([^ ]*\).*|\1|p' "$LOG" | head -1)
  [ -n "$TOKEN" ] && break
  kill -0 "$CV" 2>/dev/null || { cat "$LOG" >&2; exit 1; }
  sleep 0.2
done
[ -n "$TOKEN" ] || { echo "couchview did not print its link:" >&2; cat "$LOG" >&2; exit 1; }

echo
echo "  Open on your iPhone (Tailscale on, any network):"
echo "  https://$HOST/#k=$TOKEN"
echo
echo "  Check the path is direct, not relayed:  $TS status"
echo "  Ctrl-C to stop."
echo "  Log: $LOG"
wait "$CV"
