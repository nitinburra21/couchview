#!/usr/bin/env bash
# Fresh Mac -> ready for scripts/remote.sh. Safe to re-run; each step skips if done.
# Why: notes/412-one-command-setup-on-a-new-mac.md
set -euo pipefail
cd "$(dirname "$0")/.."
TS=/Applications/Tailscale.app/Contents/MacOS/Tailscale
todo=()

# 1. Swift toolchain
if ! xcode-select -p >/dev/null 2>&1; then
  xcode-select --install || true
  echo "Apple's build tools are installing in a dialog. Re-run scripts/setup.sh when it finishes." >&2
  exit 1
fi

# 2. Tailscale app (the CLI ships inside it)
if [ ! -x "$TS" ]; then
  if command -v brew >/dev/null; then brew install --cask tailscale-app || brew install --cask tailscale
  else todo+=("Install Tailscale: https://tailscale.com/download/mac (drag into Applications)"); fi
fi

# 3. Signed in to the same tailnet
if [ -x "$TS" ]; then
  open -a Tailscale
  if "$TS" status >/dev/null 2>&1; then echo "Tailscale: signed in as $("$TS" status --json | python3 -c 'import json,sys; s=json.load(sys.stdin); print(s["Self"]["DNSName"].rstrip("."))')"
  else todo+=("Sign in to Tailscale (menu bar icon -> Log in) with the SAME account as your iPhone"); fi
fi

# 4. Build
swift build

# 5. Permissions attach to the terminal app that runs couchview; checked from this process.
perm=$(swift - <<'EOF' 2>/dev/null || echo "? ?"
import ApplicationServices
import CoreGraphics
print(CGPreflightScreenCaptureAccess(), AXIsProcessTrusted())
EOF
)
[[ $perm == true* ]] || todo+=("System Settings -> Privacy & Security -> Screen Recording: turn on your terminal app, then reopen it")
[[ $perm == *" true" ]] || todo+=("System Settings -> Privacy & Security -> Accessibility: turn on your terminal app, then reopen it")

todo+=("Tailscale admin (login.tailscale.com/admin/machines): this Mac -> ... -> Disable key expiry")

echo
if [ ${#todo[@]} -gt 1 ]; then echo "Left for you (a person must do these):"; else echo "Built. One last thing:"; fi
for t in "${todo[@]}"; do echo "  - $t"; done
echo
echo "Then run: scripts/remote.sh   (it prints the iPhone link)"
