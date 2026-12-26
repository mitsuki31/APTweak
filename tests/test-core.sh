#!/bin/sh
# Device-free tests for core via PATH stubs.
ROOT=$(cd "$(dirname "$0")/.." && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
export STUB_LOG="$T/log"
export ERR_FILE="$T/err"
export LOG_FILE="$T/log.txt"
: > "$STUB_LOG"
for c in setprop settings cmd am dumpsys getprop uname sleep; do
    printf '#!/bin/sh\necho "%s $*" >> "$STUB_LOG"\n' "$c" > "$T/$c"
    chmod +x "$T/$c"
done
export PATH="$T:$PATH"

fail() { echo "FAIL: $1"; exit 1; }

# happy path: exit 0, every command logged
sh "$ROOT/core" --install < /dev/null > "$T/out" 2>&1 || fail "install exited $?"
grep -q 'setprop debug.hwui.renderer skiagl' "$STUB_LOG" || fail "setprop not logged"
grep -q 'settings put system peak_refresh_rate 120' "$STUB_LOG" || fail "settings not logged"

# failing command: exit 1, [FAIL] line, command still attempted
printf '#!/bin/sh\necho "boom" >&2\nexit 1\n' > "$T/setprop"
chmod +x "$T/setprop"
: > "$STUB_LOG"
sh "$ROOT/core" --install < /dev/null > "$T/out" 2>&1
[ $? -eq 1 ] || fail "expected exit 1 on setprop failure"
grep -q '\[FAIL\] setprop' "$T/out" || fail "no [FAIL] line"

echo "PASS: task 1"

# task 2: restore working setprop stub (task 1 replaced it with a failing one)
printf '#!/bin/sh\necho "setprop $*" >> "$STUB_LOG"\n' > "$T/setprop"
chmod +x "$T/setprop"

# destructive ops gated: no --yes, no stdin -> not executed
: > "$STUB_LOG"
sh "$ROOT/core" --install < /dev/null > "$T/out" 2>&1 || fail "install exited $?"
grep -q 'am kill-all' "$STUB_LOG" && fail "kill-all ran without confirmation"
grep -q 'deviceidle force-idle' "$STUB_LOG" && fail "force-idle ran without confirmation"

# --yes: destructive ops execute
: > "$STUB_LOG"
sh "$ROOT/core" --install --yes < /dev/null > "$T/out" 2>&1 || fail "install --yes exited $?"
grep -q 'am kill-all' "$STUB_LOG" || fail "kill-all missing with --yes"
grep -q 'deviceidle force-idle' "$STUB_LOG" || fail "force-idle missing with --yes"

echo "PASS: task 2"

# getprop stub honors native fallback (2nd arg) like real getprop
printf '#!/bin/sh\ncase "$1" in\n ro.product.model) echo "Test Model 15" ;;\n ro.product.build.fingerprint) echo "${2:-}" ;;\n *) echo "${2:-}" ;;\nesac\n' > "$T/getprop"
chmod +x "$T/getprop"
sh "$ROOT/core" --install --yes < /dev/null > "$T/out" 2>&1 || fail "install exited $?"
grep -q 'Build Fingerprint :  Unknown' "$T/out" || fail "no Unknown fallback"
grep -q 'Device Model      :  Test Model 15' "$T/out" || fail "model with space lost"

# root check: POSIX =, value 1 -> true
printf '#!/bin/sh\n[ "$1" = "persist.sys.is_root" ] && echo 1 || echo "${2:-}"\n' > "$T/getprop"
chmod +x "$T/getprop"
sh "$ROOT/core" --install --yes < /dev/null > "$T/out" 2>&1 || fail "install exited $?"
grep -q 'Device Rooted     :  true' "$T/out" || fail "root check broken"

echo "PASS: task 3"

: > "$STUB_LOG"
sh "$ROOT/core" --install --yes < /dev/null > "$T/out" 2>&1 || fail "install exited $?"
# no duplicate setprop of same key
dupes=$(grep -o 'setprop [A-Za-z_.]*' "$STUB_LOG" | sort | uniq -d)
[ -z "$dupes" ] || fail "duplicate setprop: $dupes"
# fps_divisor set to non-default
grep -q 'setprop debug.hwui.fps_divisor 2' "$STUB_LOG" || fail "fps_divisor not 2"

echo "PASS: task 4"

# snapshot written at install; restore applied at uninstall
export BACKUP_FILE="$T/backup.txt"
printf '#!/bin/sh\nif [ "$1" = get ]; then echo old_value; else echo "settings $*" >> "$STUB_LOG"; exit 0; fi\n' > "$T/settings"
chmod +x "$T/settings"
sh "$ROOT/core" --install --yes < /dev/null > "$T/out" 2>&1 || fail "install exited $?"
[ -s "$BACKUP_FILE" ] || fail "no backup file written"
grep -q 'peak_refresh_rate' "$BACKUP_FILE" || fail "backup missing key"
: > "$STUB_LOG"
sh "$ROOT/core" --uninstall --yes < /dev/null > "$T/out" 2>&1 || fail "uninstall exited $?"
grep -q 'thermalservice reset' "$STUB_LOG" || fail "no thermal reset"
grep -q 'settings put system peak_refresh_rate old_value' "$STUB_LOG" || fail "no restore"

echo "PASS: task 5"

# old device: cmd power lacks the subcommand -> skip, not crash
printf '#!/bin/sh\necho "cmd $*" >> "$STUB_LOG"\ncase "$1" in\n power|thermalservice) echo "usage: $1 <something-else>" ;;\n *) echo ok ;;\nesac\n' > "$T/cmd"
chmod +x "$T/cmd"
: > "$STUB_LOG"
sh "$ROOT/core" --install --yes < /dev/null > "$T/out" 2>&1
[ $? -eq 0 ] || fail "install failed on old device"
grep -q '\[SKIP\]' "$T/out" || fail "no skip reported"

# modern device: subcommands listed -> guarded commands run
printf '#!/bin/sh\necho "cmd $*" >> "$STUB_LOG"\ncase "$1" in\n power) echo " set-fixed-performance-mode-enabled [true|false]" ;;\n thermalservice) echo " override-status <status>" ;;\nesac\n' > "$T/cmd"
chmod +x "$T/cmd"
: > "$STUB_LOG"
sh "$ROOT/core" --install --yes < /dev/null > "$T/out" 2>&1 || fail "install exited $?"
grep -q 'cmd thermalservice override-status 0' "$STUB_LOG" || fail "thermalservice not run on modern device"
grep -q 'cmd power set-fixed-performance-mode-enabled true' "$STUB_LOG" || fail "power not run on modern device"

echo "PASS: task 6"

# help flag
sh "$ROOT/core" --help < /dev/null > "$T/out" 2>&1 || fail "--help exited $?"
grep -qi 'usage' "$T/out" || fail "no usage text"

# extra args rejected
sh "$ROOT/core" --install extra < /dev/null > "$T/out" 2>&1
[ $? -eq 1 ] || fail "extra args accepted"

# OEM gating: Samsung -> sem key applied
printf '#!/bin/sh\n[ "$1" = ro.product.manufacturer ] && echo Samsung || echo ""\n' > "$T/getprop"
chmod +x "$T/getprop"
: > "$STUB_LOG"
sh "$ROOT/core" --install --yes < /dev/null > "$T/out" 2>&1 || fail "install exited $?"
grep -q 'sem_enhanced_cpu_responsiveness' "$STUB_LOG" || fail "Samsung key skipped"

echo "PASS: task 7"

# dry-run: tweak commands printed, none executed
: > "$STUB_LOG"
sh "$ROOT/core" --install --yes --dry-run < /dev/null > "$T/out" 2>&1 || fail "dry-run exited $?"
grep -Eq '^(setprop|settings|cmd|am|dumpsys) ' "$STUB_LOG" && fail "dry-run executed commands"
grep -q '\[CMD\] setprop debug.hwui.renderer skiagl' "$T/out" || fail "no printed commands"
grep -Fq 'completed\n' "$T/out" && fail "literal backslash-n in info output"

# status: table with current/expected
sh "$ROOT/core" --status < /dev/null > "$T/out" 2>&1 || fail "--status exited $?"
grep -q 'debug.hwui.renderer' "$T/out" || fail "status missing property"
grep -q 'peak_refresh_rate' "$T/out" || fail "status missing setting"

echo "PASS: task 8"

# mild: no cmd thermalservice/power calls
: > "$STUB_LOG"
sh "$ROOT/core" --install --yes --preset mild < /dev/null > "$T/out" 2>&1 || fail "mild exited $?"
grep -q 'cmd thermalservice' "$STUB_LOG" && fail "mild ran thermal command"
grep -q 'setprop debug.hwui.renderer skiagl' "$STUB_LOG" || fail "mild skipped properties"

# unknown preset rejected
sh "$ROOT/core" --install --preset turbo < /dev/null > "$T/out" 2>&1
[ $? -eq 1 ] || fail "unknown preset accepted"

echo "PASS: task 9"

# no action -> usage, exit 1
sh "$ROOT/core" < /dev/null > "$T/out" 2>&1
[ $? -eq 1 ] || fail "no action accepted"

# stderr on exit 0 counts as failure
printf '#!/bin/sh\necho "warning: rejected" >&2\nexit 0\n' > "$T/setprop"
chmod +x "$T/setprop"
sh "$ROOT/core" --install --yes < /dev/null > "$T/out" 2>&1
[ $? -eq 1 ] || fail "stderr on exit 0 ignored"
grep -q '\[FAIL\] setprop' "$T/out" || fail "stderr fail not reported"
printf '#!/bin/sh\necho "setprop $*" >> "$STUB_LOG"\n' > "$T/setprop"
chmod +x "$T/setprop"

# uninstall clears properties whose original value was empty
rm -f "$BACKUP_FILE"
sh "$ROOT/core" --install --yes < /dev/null > "$T/out" 2>&1 || fail "install exited $?"
: > "$STUB_LOG"
sh "$ROOT/core" --uninstall --yes < /dev/null > "$T/out" 2>&1 || fail "uninstall exited $?"
grep -q '^setprop debug.hwui.renderer $' "$STUB_LOG" || fail "empty property not restored"

# repeated install preserves original snapshot
rm -f "$BACKUP_FILE"
printf '#!/bin/sh\nif [ "$1" = get ]; then cat "$T/val" 2>/dev/null || echo old_value; else echo "settings $*" >> "$STUB_LOG"; fi\n' > "$T/settings"
chmod +x "$T/settings"
echo old_value > "$T/val"
sh "$ROOT/core" --install --yes < /dev/null > "$T/out" 2>&1 || fail "first install exited $?"
echo tweaked > "$T/val"
sh "$ROOT/core" --install --yes < /dev/null > "$T/out" 2>&1 || fail "second install exited $?"
grep -q '^setting|system:peak_refresh_rate|old_value$' "$BACKUP_FILE" || fail "backup overwritten on reinstall"

# status skips OEM keys on non-OEM manufacturer
printf '#!/bin/sh\n[ "$1" = ro.product.manufacturer ] && echo Google || echo ""\n' > "$T/getprop"
chmod +x "$T/getprop"
sh "$ROOT/core" --status < /dev/null > "$T/out" 2>&1 || fail "--status exited $?"
grep -q 'rakuten_denwa' "$T/out" && fail "status listed OEM key on non-OEM device"
grep -q 'peak_refresh_rate' "$T/out" || fail "status missing common key"

echo "PASS: task 11 fixes"
