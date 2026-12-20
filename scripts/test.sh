#!/bin/zsh
# Every automated test: Swift core, page JS, and the end-to-end browser run.
# notes/500-test-strategy.md
set -uo pipefail
cd "${0:A:h}/.."
# swift-testing lives here when only the Command Line Tools are installed, and its
# Foundation overlay ships without a module, so cross-import overlays are off (notes/409).
F=/Library/Developer/CommandLineTools/Library/Developer/Frameworks
fail=0

echo "== Swift (CouchviewCore)"
swift test -Xswiftc -F -Xswiftc $F -Xswiftc -Xfrontend -Xswiftc -disable-cross-import-overlays -Xlinker -F -Xlinker $F -Xlinker -rpath -Xlinker $F 2>&1 \
  | grep -E "✘|error:|Test run with" | tail -15
[[ ${pipestatus[1]} == 0 ]] || fail=1

echo "== JavaScript (web/)"
node --test Tests/js/ 2>&1 | grep -E "^ℹ (tests|pass|fail)|^not ok|✖" ; [[ ${pipestatus[1]} == 0 ]] || fail=1

echo "== Protocol and network (Tests/e2e/protocol.mjs)"
swift build --product couchview >/dev/null 2>&1
node Tests/e2e/protocol.mjs 2>&1 | tail -3; [[ ${pipestatus[1]} == 0 ]] || fail=1

echo "== Browser end to end (Tests/e2e/browser.mjs)"
node Tests/e2e/browser.mjs 2>&1 | tail -2; [[ ${pipestatus[1]} == 0 ]] || fail=1

exit $fail
