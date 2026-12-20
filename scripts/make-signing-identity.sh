#!/bin/zsh
# One-time: make a stable, self-signed code-signing identity for couchview builds.
#
# Why: macOS remembers Screen Recording and Accessibility grants by the app's code
# signature. An ad-hoc signature changes on every build, so every rebuild would
# silently lose both grants. A certificate that never changes keeps them.
# notes/601-couchview-as-a-mac-app.md
#
# It lives in its own keychain (so the build never prompts for your login keychain)
# and is trusted for code signing only. macOS asks for your password ONCE, to record
# that trust. Nothing here is sent anywhere.
set -euo pipefail

DIR="$HOME/Library/Application Support/couchview-build"
KC="$DIR/signing.keychain-db"
NAME="couchview local code signing"
mkdir -p "$DIR"; chmod 700 "$DIR"

if [[ -f "$KC" ]]; then
  echo "Already exists: $KC"
  exit 0
fi

OPENSSL=/opt/homebrew/bin/openssl; [[ -x $OPENSSL ]] || OPENSSL=openssl
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
PASS=$(LC_ALL=C tr -dc 'A-Za-z0-9' </dev/urandom | head -c 32)
print -r -- "$PASS" > "$DIR/keychain-password"; chmod 600 "$DIR/keychain-password"

cat > "$TMP/cs.cnf" <<CNF
[req]
distinguished_name = dn
x509_extensions = ext
prompt = no
[dn]
CN = $NAME
[ext]
basicConstraints = critical, CA:false
keyUsage = critical, digitalSignature
extendedKeyUsage = critical, codeSigning
CNF
"$OPENSSL" req -x509 -newkey rsa:2048 -nodes -keyout "$TMP/k.pem" -out "$TMP/c.pem" -days 3650 -config "$TMP/cs.cnf" 2>/dev/null
# macOS's importer only reads the old PKCS#12 encryption; OpenSSL 3 needs -legacy.
"$OPENSSL" pkcs12 -export -legacy -inkey "$TMP/k.pem" -in "$TMP/c.pem" -out "$TMP/id.p12" \
  -passout "pass:$PASS" -name "$NAME" 2>/dev/null \
  || "$OPENSSL" pkcs12 -export -inkey "$TMP/k.pem" -in "$TMP/c.pem" -out "$TMP/id.p12" -passout "pass:$PASS" -name "$NAME"

security create-keychain -p "$PASS" "$KC"
security set-keychain-settings "$KC"            # no auto-lock
security unlock-keychain -p "$PASS" "$KC"
security import "$TMP/id.p12" -k "$KC" -P "$PASS" -T /usr/bin/codesign >/dev/null
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$PASS" "$KC" >/dev/null

echo "macOS will now ask for your password to trust this certificate for code signing…"
security add-trusted-cert -r trustRoot -p codeSign -k "$KC" "$TMP/c.pem"

security find-identity -v -p codesigning "$KC"
echo "✓ Signing identity ready. scripts/build.sh will use it from now on."
