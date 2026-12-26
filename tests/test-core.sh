#!/bin/sh
# Device-free tests for core via PATH stubs.
ROOT=$(cd "$(dirname "$0")/.." && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
export STUB_LOG="$T/log"
: > "$STUB_LOG"
for c in setprop settings cmd am dumpsys getprop uname sleep; do
    printf '#!/bin/sh\necho "%s $*" >> "$STUB_LOG"\n' "$c" > "$T/$c"
    chmod +x "$T/$c"
done
export PATH="$T:$PATH"

fail() { echo "FAIL: $1"; exit 1; }

# happy path: exit 0, every command logged
sh "$ROOT/core" --install > "$T/out" 2>&1 || fail "install exited $?"
grep -q 'setprop debug.hwui.renderer skiagl' "$STUB_LOG" || fail "setprop not logged"
grep -q 'settings put system peak_refresh_rate 120' "$STUB_LOG" || fail "settings not logged"

# failing command: exit 1, [FAIL] line, command still attempted
printf '#!/bin/sh\necho "boom" >&2\nexit 1\n' > "$T/setprop"
chmod +x "$T/setprop"
: > "$STUB_LOG"
sh "$ROOT/core" --install > "$T/out" 2>&1
[ $? -eq 1 ] || fail "expected exit 1 on setprop failure"
grep -q '\[FAIL\] setprop' "$T/out" || fail "no [FAIL] line"

echo "PASS: task 1"
