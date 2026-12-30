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

smoke() {
    local body code
    body=$(fetch /)
    grep -q '<title>PasswordQuest</title>' <<< "$body"
    body=$(fetch /admin.html)
    grep -q '<title>PasswordQuest — Admin</title>' <<< "$body"
    # Repo internals must stay hidden.
    code=$(curl -s -o /dev/null -w '%{http_code}' --resolve "$SITE:443:127.0.0.1" "https://$SITE/.git/HEAD")
    [ "$code" = "404" ]
}

cd "$REPO"
PREV_COMMIT=$(git rev-parse HEAD)
git fetch origin main
git checkout -q -B main origin/main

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
