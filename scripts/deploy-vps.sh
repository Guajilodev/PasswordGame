#!/usr/bin/env bash
# Post-merge deploy for PasswordQuest on the ovhGuaji VPS.
#
# Runs AS ROOT from the production checkout, triggered by the deployer
# user's SSH forced command. Updates main, validates and reloads Caddy,
# and re-runs the smoke checks. On smoke failure it rolls back to the
# previous commit and exits nonzero.
set -euo pipefail
export LC_ALL=C

REPO=/var/www/guajilodev/PasswordGame
SITE=passwordgame.guajilodev.com
CADDYFILE=/etc/caddy/Caddyfile

# fetch <path>: body of the deployed site, verified against 127.0.0.1 so
# the smoke does not depend on external DNS.
fetch() {
    curl -fsS --resolve "$SITE:443:127.0.0.1" "https://$SITE$1"
}

# smoke:begin
smoke() {
    local body code path f
    # errexit is suppressed inside a function used as an if condition, so
    # every assertion returns explicitly.
    body=$(fetch /) || return 1
    grep -q '<title>PasswordQuest</title>' <<< "$body" || return 1
    body=$(fetch /admin.html) || return 1
    grep -q '<title>PasswordQuest — Admin</title>' <<< "$body" || return 1
    # Repo internals must stay hidden: one probe per path the Caddyfile
    # hides and that exists in the checkout. odd/tasks is enumerated from
    # the checkout so a new task doc is covered without editing this list.
    local hidden=(/.git/HEAD /.github/CODEOWNERS /scripts/deploy-vps.sh /README.md /SECURITY.md)
    for f in odd/tasks/*.md; do
        [ -e "$f" ] || continue
        hidden+=("/$f")
    done
    for path in "${hidden[@]}"; do
        code=$(curl -s -o /dev/null -w '%{http_code}' --resolve "$SITE:443:127.0.0.1" "https://$SITE$path") || return 1
        [ "$code" = "404" ] || return 1
    done
}
# smoke:end

cd "$REPO"
PREV_COMMIT=$(git rev-parse HEAD)
git fetch -q origin main
git checkout -q -B main FETCH_HEAD

caddy validate --config "$CADDYFILE" --envfile /etc/caddy/.env
systemctl reload caddy

if smoke; then
    printf 'DEPLOY OK %s\n' "$(git rev-parse --short HEAD)"
else
    printf 'Smoke suite failed; rolling back to %s\n' "$PREV_COMMIT"
    git reset --hard "$PREV_COMMIT"
    systemctl reload caddy
    echo ROLLBACK
    exit 1
fi
