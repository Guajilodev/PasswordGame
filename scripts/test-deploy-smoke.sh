#!/usr/bin/env bash
# Regression test for smoke() in scripts/deploy-vps.sh.
# errexit is suppressed inside a function used as an if condition, so a
# broken title assertion must fail the smoke explicitly (review finding
# R3-SMOKE-ERREXIT / R4-smoke-last-status-masks-failures).
# The smoke() block is delimited by explicit markers in deploy-vps.sh so a
# body that grows a nested block can never be silently truncated here.
set -euo pipefail
cd "$(dirname "$0")/.."

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
sed -n '/^# smoke:begin$/,/^# smoke:end$/p' scripts/deploy-vps.sh > "$work/smoke-fn.sh"
[ -s "$work/smoke-fn.sh" ] || { echo "FAIL: smoke:begin/smoke:end markers not found"; exit 1; }
grep -q '^smoke() {$' "$work/smoke-fn.sh" || { echo "FAIL: marked block does not define smoke()"; exit 1; }
[ "$(grep -v '^# smoke:end$' "$work/smoke-fn.sh" | tail -n1)" = "}" ] \
    || { echo "FAIL: marked smoke block does not end with }"; exit 1; }

cat > "$work/harness.sh" <<'EOF'
set -euo pipefail
SITE=example.invalid
CASE="$1"
FN="$2"
fetch() {
    case "$1" in
        /) case "$CASE" in
               good|admin_bad|hidden_public|odd_public|custom_doc) printf '<title>PasswordQuest</title>\n' ;;
               *) printf '<title>Broken</title>\n' ;;
           esac ;;
        /admin.html) case "$CASE" in
               admin_bad) printf '<title>Broken admin</title>\n' ;;
               *) printf '<title>PasswordQuest — Admin</title>\n' ;;
           esac ;;
    esac
}
curl() {
    local last="" path
    for arg in "$@"; do last="$arg"; done
    path="${last#https://$SITE}"
    # Hidden paths answer 404 unless this case publishes one of them.
    case "$CASE" in
        hidden_public) [ "$path" = "/.github/CODEOWNERS" ] && printf '200' || printf '404' ;;
        odd_public) case "$path" in /odd/tasks/*.md) printf '200' ;; *) printf '404' ;; esac ;;
        custom_doc) [ "$path" = "/odd/tasks/zz-custom.md" ] && printf '200' || printf '404' ;;
        *) printf '404' ;;
    esac
}
. "$FN"
if smoke; then echo PASS; else echo FAIL; fi
EOF

expect() {
    local case_name="$1" want="$2" dir="${3:-.}" got
    got=$(cd "$dir" && bash "$work/harness.sh" "$case_name" "$work/smoke-fn.sh")
    if [ "$got" != "$want" ]; then
        echo "FAIL: case=$case_name want=$want got=$got"
        exit 1
    fi
    echo "OK: case=$case_name -> $got"
}

expect good PASS
expect bad FAIL
expect admin_bad FAIL
expect hidden_public FAIL
expect odd_public FAIL
# A task doc that only exists in this checkout must be probed too: the smoke
# enumerates odd/tasks/*.md from the checkout instead of a fixed list.
mkdir -p "$work/checkout/odd/tasks"
: > "$work/checkout/odd/tasks/zz-custom.md"
expect custom_doc FAIL "$work/checkout"
