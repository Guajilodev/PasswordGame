#!/usr/bin/env bash
# Regression test for smoke() in scripts/deploy-vps.sh.
# errexit is suppressed inside a function used as an if condition, so a
# broken title assertion must fail the smoke explicitly (review finding
# R3-SMOKE-ERREXIT / R4-smoke-last-status-masks-failures).
set -euo pipefail
cd "$(dirname "$0")/.."

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
awk '/^smoke\(\) \{/,/^\}/' scripts/deploy-vps.sh > "$work/smoke-fn.sh"
[ -s "$work/smoke-fn.sh" ] || { echo "FAIL: smoke() not found"; exit 1; }

cat > "$work/harness.sh" <<'EOF'
set -euo pipefail
SITE=example.invalid
CASE="$1"
FN="$2"
fetch() {
    case "$1" in
        /) if [ "$CASE" = good ]; then printf '<title>PasswordQuest</title>\n'; else printf '<title>Broken</title>\n'; fi ;;
        /admin.html) printf '<title>PasswordQuest — Admin</title>\n' ;;
    esac
}
curl() { printf '404'; }
. "$FN"
if smoke; then echo PASS; else echo FAIL; fi
EOF

expect() {
    local case_name="$1" want="$2" got
    got=$(bash "$work/harness.sh" "$case_name" "$work/smoke-fn.sh")
    if [ "$got" != "$want" ]; then
        echo "FAIL: case=$case_name want=$want got=$got"
        exit 1
    fi
    echo "OK: case=$case_name -> $got"
}

expect good PASS
expect bad FAIL
